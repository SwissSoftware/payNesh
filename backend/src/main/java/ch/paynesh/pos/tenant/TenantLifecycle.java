package ch.paynesh.pos.tenant;

import java.time.Duration;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;
import java.util.concurrent.atomic.AtomicInteger;

import org.flywaydb.core.Flyway;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.DisposableBean;
import org.springframework.beans.factory.ObjectProvider;

import com.zaxxer.hikari.HikariDataSource;

/**
 * Loads and drops the businesses of the shared backend (design D5). Loading a business opens its pool, migrates its
 * database, and runs its {@link TenantStartup} work; only then is it {@link State#READY}. Loading runs on one
 * background thread, one business at a time, so a start with many businesses does not open all pools at once. A failure
 * is caught and logged with the business code; that business is {@link State#FAILED} and answers 503, the others are
 * not affected. Dropping a business stops routing to it, waits up to {@link #DRAIN} for its running requests, closes its
 * pool, and forgets its in-memory state.
 */
public class TenantLifecycle implements TenantDirectory, DisposableBean {

	static final Duration DRAIN = Duration.ofSeconds(10);

	private static final Logger log = LoggerFactory.getLogger(TenantLifecycle.class);

	public enum State {

		/** Being loaded: requests get 503 with Retry-After. */
		STARTING,
		/** Serves requests. */
		READY,
		/** Could not be loaded; see {@link Entry#reason()}. Requests get 503. */
		FAILED,
		/** Being dropped: running requests finish, new ones get 503. */
		REMOVING

	}

	/** A business known to the lifecycle and its state. */
	public static final class Entry {

		private final Tenant tenant;

		private volatile State state = State.STARTING;

		private volatile String reason;

		private final AtomicInteger running = new AtomicInteger();

		Entry(Tenant tenant) {
			this.tenant = tenant;
		}

		public Tenant tenant() {
			return tenant;
		}

		public State state() {
			return state;
		}

		/** Why loading failed, or null. */
		public String reason() {
			return reason;
		}

		/** Counts a request that starts; false (and not counted) unless the business is ready. */
		public boolean enter() {
			running.incrementAndGet();
			if (state != State.READY) {
				running.decrementAndGet();
				return false;
			}
			return true;
		}

		/** A request counted by {@link #enter()} is done. */
		public void leave() {
			running.decrementAndGet();
		}

	}

	private final Tenants tenants;

	private final TenantPools pools;

	private final ObjectProvider<TenantStartup> startups;

	private final java.nio.file.Path imageRoot;

	private final String[] migrationLocations;

	private final Map<String, Entry> entries = new ConcurrentHashMap<>();

	private final ExecutorService worker = Executors
		.newSingleThreadExecutor(Thread.ofPlatform().daemon().name("tenant-lifecycle").factory());

	public TenantLifecycle(Tenants tenants, TenantPools pools, ObjectProvider<TenantStartup> startups,
			java.nio.file.Path imageRoot, String[] migrationLocations) {
		this.tenants = tenants;
		this.pools = pools;
		this.startups = startups;
		this.imageRoot = imageRoot.toAbsolutePath();
		this.migrationLocations = migrationLocations.clone();
	}

	/** The business {@code code}, in whatever state, or empty if unknown. */
	public Optional<Entry> find(String code) {
		return Optional.ofNullable(entries.get(code));
	}

	@Override
	public List<Tenant> ready() {
		return entries.values().stream().filter(e -> e.state == State.READY).map(Entry::tenant).toList();
	}

	/** Whether {@code code} is ready and its database answers (spec hosted-installations, "Health per business"). */
	public boolean healthy(String code) {
		Entry entry = entries.get(code);
		HikariDataSource pool = pools.get(code);
		if (entry == null || entry.state != State.READY || pool == null) {
			return false;
		}
		try (var connection = pool.getConnection()) {
			return connection.isValid(2);
		}
		catch (Exception ex) {
			log.warn("Database of business {} does not answer: {}", code, ex.getMessage());
			return false;
		}
	}

	/** Loads a business in the background. Known at once, as {@link State#STARTING}. */
	public void add(TenantRegistry.Entry config) {
		var tenant = new Tenant(config.code(), imageRoot.resolve(config.code()), config.initialLanguage());
		entries.putIfAbsent(config.code(), new Entry(tenant));
		worker.execute(() -> load(config, tenant));
	}

	/** Drops a business in the background. New requests are rejected at once. */
	public void remove(String code) {
		Entry entry = entries.get(code);
		if (entry == null) {
			return;
		}
		entry.state = State.REMOVING;
		worker.execute(() -> drop(code));
	}

	/** Waits until all additions and removals requested so far are done; for tests and start-up checks. */
	public void awaitIdle(Duration timeout) throws InterruptedException, TimeoutException {
		try {
			worker.submit(() -> {
			}).get(timeout.toMillis(), TimeUnit.MILLISECONDS);
		}
		catch (ExecutionException ex) {
			throw new IllegalStateException(ex);
		}
	}

	private void load(TenantRegistry.Entry config, Tenant tenant) {
		// Replaces the placeholder of add(); additions and removals run in order on this thread.
		var entry = new Entry(tenant);
		entries.put(config.code(), entry);
		long start = System.nanoTime();
		try {
			HikariDataSource pool = pools.open(config);
			Flyway.configure().dataSource(pool).locations(migrationLocations).load().migrate();
			try (Tenants.Binding ignored = Tenants.bind(tenant)) {
				startups.orderedStream().forEach(startup -> startup.start(tenant));
			}
			entry.state = State.READY;
			log.info("Business {} is ready ({} ms)", tenant.code(), (System.nanoTime() - start) / 1_000_000);
		}
		catch (RuntimeException | Error ex) {
			entry.reason = ex.getMessage();
			entry.state = State.FAILED;
			pools.close(tenant.code());
			log.error("Business {} could not be loaded and answers 503: {}", tenant.code(), ex.getMessage(), ex);
		}
	}

	private void drop(String code) {
		Entry entry = entries.get(code);
		if (entry == null) {
			return;
		}
		entry.state = State.REMOVING;
		long deadline = System.nanoTime() + DRAIN.toNanos();
		while (entry.running.get() > 0 && System.nanoTime() < deadline) {
			try {
				Thread.sleep(50);
			}
			catch (InterruptedException ex) {
				Thread.currentThread().interrupt();
				break;
			}
		}
		if (entry.running.get() > 0) {
			log.warn("Business {} still has {} running request(s) after {}; closing its database pool anyway", code,
					entry.running.get(), DRAIN);
		}
		entries.remove(code, entry);
		pools.close(code);
		tenants.drop(code);
		log.info("Business {} is no longer served", code);
	}

	@Override
	public void destroy() {
		worker.shutdownNow();
		pools.closeAll();
	}

}
