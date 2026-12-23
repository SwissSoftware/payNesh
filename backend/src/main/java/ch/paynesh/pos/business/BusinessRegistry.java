package ch.paynesh.pos.business;

import java.nio.file.Path;
import java.sql.Connection;
import java.sql.SQLException;
import java.sql.SQLTransientConnectionException;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.function.Consumer;

import javax.sql.DataSource;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.DisposableBean;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Conditional;
import org.springframework.stereotype.Component;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;

import ch.paynesh.pos.business.TenantFiles.Tenant;

/**
 * The businesses of a shared hosted backend (change share-hosted-backend, design D3, D4): the registry read from
 * {@code tenants/*.env}, one lazy connection pool per business, and whether each business can be served.
 * <p>
 * A business is served while its state runs, its database was migrated, and its database accepts connections. A pool
 * that cannot connect marks its business unavailable for {@code pos.tenants.retry-after}; the next request after that
 * tries again, so a database that is back is used again without an operator action. Other businesses are not
 * affected.
 */
@Component
@Conditional(MultiBusinessCondition.class)
public class BusinessRegistry implements CurrentBusiness.BusinessDirectory, DisposableBean {

	/** Database migration of a business (design D5). */
	public enum Migration {
		PENDING, RUNNING, DONE, FAILED
	}

	/** What a request to a business gets. */
	public enum Answer {
		SERVE, NOT_AVAILABLE
	}

	/** One business as {@code GET /internal/businesses} shows it. */
	public record BusinessView(String code, String state, boolean served, String migration, String migrationError,
			PoolView pool) {
	}

	/** Connections of a business's pool; null while it has none. */
	public record PoolView(int active, int idle, int total, int max) {
	}

	/** Businesses whose database must be migrated, and businesses that stopped running or were removed. */
	record Changes(List<String> toMigrate, List<String> stopped) {
	}

	private static final Logger log = LoggerFactory.getLogger(BusinessRegistry.class);

	private static final Duration IDLE_TIMEOUT = Duration.ofMinutes(2);

	private static final Duration CONNECTION_TIMEOUT = Duration.ofSeconds(5);

	private static final class Business {

		volatile Tenant tenant;

		volatile HikariDataSource pool;

		volatile Migration migration = Migration.PENDING;

		volatile String migrationError;

		volatile Instant unavailableUntil;

	}

	private final Path dir;

	private final String dbUrl;

	private final int poolSize;

	private final Duration retryAfter;

	private final Clock clock = Clock.systemUTC();

	/** One housekeeping thread for all pools instead of one per pool. */
	private final ScheduledExecutorService housekeeping = Executors.newSingleThreadScheduledExecutor(r -> {
		Thread t = new Thread(r, "pool-housekeeping");
		t.setDaemon(true);
		return t;
	});

	private final Map<String, Business> businesses = new ConcurrentHashMap<>();

	public BusinessRegistry(@Value("${pos.tenants-dir}") Path dir, @Value("${pos.tenants.db-url}") String dbUrl,
			@Value("${spring.datasource.hikari.maximum-pool-size:10}") int poolSize,
			@Value("${pos.tenants.retry-after:10s}") Duration retryAfter) {
		this.dir = dir;
		this.dbUrl = dbUrl;
		this.poolSize = poolSize;
		this.retryAfter = retryAfter;
	}

	/**
	 * Reads the registry again. New and changed businesses take effect at once; a business that stops running or is
	 * removed loses its pool, after running transactions ended (Hikari waits for them), so its database can be
	 * dropped and restored.
	 */
	synchronized Changes reload() {
		Map<String, Tenant> read = TenantFiles.read(dir);
		List<String> toMigrate = new ArrayList<>();
		List<String> stopped = new ArrayList<>();
		for (String code : List.copyOf(businesses.keySet())) {
			if (!read.containsKey(code)) {
				Business removed = businesses.remove(code);
				closePool(code, removed);
				stopped.add(code);
				log.info("Business {} removed", code);
			}
		}
		for (Tenant tenant : read.values()) {
			String code = tenant.code();
			Business b = businesses.computeIfAbsent(code, c -> new Business());
			Tenant old = b.tenant;
			b.tenant = tenant;
			boolean wasRunning = old != null && old.state().running();
			if (old != null && !old.dbPassword().equals(tenant.dbPassword())) {
				closePool(code, b);
			}
			if (old == null || old.state() != tenant.state()) {
				log.info("Business {} is {}", code, tenant.state().value());
			}
			if (!tenant.state().running()) {
				closePool(code, b);
				b.migration = Migration.PENDING;
				b.migrationError = null;
				b.unavailableUntil = null;
				if (wasRunning) {
					stopped.add(code);
				}
			}
			else if (b.migration == Migration.PENDING || b.migration == Migration.FAILED) {
				toMigrate.add(code);
			}
		}
		return new Changes(toMigrate, stopped);
	}

	/** Whether a request to business {@code code} is served or gets "not available". */
	public Answer answer(String code) {
		Business b = code == null ? null : businesses.get(code);
		if (b == null || !b.tenant.state().running() || b.migration != Migration.DONE) {
			return Answer.NOT_AVAILABLE;
		}
		Instant until = b.unavailableUntil;
		return until != null && clock.instant().isBefore(until) ? Answer.NOT_AVAILABLE : Answer.SERVE;
	}

	/** Codes of the businesses that are served now, sorted. */
	public List<String> served() {
		return new TreeMap<>(businesses).keySet().stream().filter(c -> answer(c) == Answer.SERVE).toList();
	}

	@Override
	public void forEachServed(Consumer<String> action) {
		for (String code : served()) {
			try {
				action.accept(code);
			}
			catch (RuntimeException ex) {
				log.warn("Business {}: background job failed", code, ex);
			}
		}
	}

	@Override
	public void connectionLost(String code) {
		Business b = businesses.get(code);
		HikariDataSource pool = b == null ? null : b.pool;
		if (pool != null && !pool.isClosed() && pool.getHikariPoolMXBean() != null) {
			pool.getHikariPoolMXBean().softEvictConnections();
			log.warn("Business {}: database ended a connection in use; dropped the pooled connections", code);
		}
	}

	public List<BusinessView> list() {
		List<BusinessView> views = new ArrayList<>();
		new TreeMap<>(businesses).forEach((code, b) -> {
			HikariDataSource pool = b.pool;
			PoolView poolView = null;
			if (pool != null && !pool.isClosed() && pool.getHikariPoolMXBean() != null) {
				var mx = pool.getHikariPoolMXBean();
				poolView = new PoolView(mx.getActiveConnections(), mx.getIdleConnections(), mx.getTotalConnections(),
						pool.getMaximumPoolSize());
			}
			views.add(new BusinessView(code, b.tenant.state().value(), answer(code) == Answer.SERVE,
					b.migration.name().toLowerCase(), b.migrationError, poolView));
		});
		return views;
	}

	/** The initial language of a business from its registry file; empty keeps the default. */
	String initialLanguage(String code) {
		Business b = businesses.get(code);
		return b == null ? "" : b.tenant.initialLanguage();
	}

	/**
	 * A connection to the database of business {@code code}, for the routing data source. Throws
	 * {@link BusinessUnavailableException} when the business does not run or its database does not accept
	 * connections.
	 */
	Connection connection(String code) throws SQLException {
		Business b = businesses.get(code);
		if (b == null || !b.tenant.state().running()) {
			throw new BusinessUnavailableException(code, null);
		}
		HikariDataSource pool = pool(code, b);
		try {
			Connection connection = pool.getConnection();
			if (b.unavailableUntil != null) {
				b.unavailableUntil = null;
				log.info("Business {}: database is reachable again", code);
			}
			return connection;
		}
		catch (SQLTransientConnectionException ex) {
			// Hikari gives the last connection failure as cause; without one, the pool is only busy.
			if (ex.getCause() == null) {
				throw ex;
			}
			markUnavailable(code, b, ex);
			throw new BusinessUnavailableException(code, ex);
		}
		catch (SQLException ex) {
			if (pool.isClosed()) {
				throw new BusinessUnavailableException(code, ex);
			}
			throw ex;
		}
	}

	/** The pool of a running business, for its migration. */
	DataSource dataSource(String code) throws SQLException {
		Business b = businesses.get(code);
		if (b == null || !b.tenant.state().running()) {
			throw new BusinessUnavailableException(code, null);
		}
		return pool(code, b);
	}

	/** Records the start or result of a migration; ignored if the business was removed or stopped meanwhile. */
	void migration(String code, Migration migration, String error) {
		Business b = businesses.get(code);
		if (b == null || !b.tenant.state().running()) {
			return;
		}
		b.migration = migration;
		b.migrationError = error;
		if (migration == Migration.DONE) {
			b.unavailableUntil = null;
		}
	}

	Migration migration(String code) {
		Business b = businesses.get(code);
		return b == null ? null : b.migration;
	}

	private void markUnavailable(String code, Business b, Exception ex) {
		Instant previous = b.unavailableUntil;
		b.unavailableUntil = clock.instant().plus(retryAfter);
		if (previous == null) {
			log.warn("Business {}: database does not accept connections; not available until it does ({})", code,
					ex.getCause() == null ? ex.getMessage() : ex.getCause().getMessage());
		}
	}

	private HikariDataSource pool(String code, Business b) throws SQLException {
		HikariDataSource pool = b.pool;
		if (pool != null) {
			return pool;
		}
		synchronized (b) {
			if (b.pool == null) {
				Tenant tenant = b.tenant;
				if (!tenant.state().running()) {
					throw new BusinessUnavailableException(code, null);
				}
				b.pool = createPool(tenant);
			}
			return b.pool;
		}
	}

	private HikariDataSource createPool(Tenant tenant) {
		var config = new HikariConfig();
		config.setPoolName("pos-" + tenant.code());
		config.setJdbcUrl(dbUrl + tenant.role());
		config.setUsername(tenant.role());
		config.setPassword(tenant.dbPassword());
		config.setMaximumPoolSize(poolSize);
		// An idle business holds no connection (design D4).
		config.setMinimumIdle(0);
		config.setIdleTimeout(IDLE_TIMEOUT.toMillis());
		config.setConnectionTimeout(CONNECTION_TIMEOUT.toMillis());
		// Never fail when the pool is created; a database that is down shows on first use.
		config.setInitializationFailTimeout(-1);
		config.setScheduledExecutor(housekeeping);
		return new HikariDataSource(config);
	}

	private static void closePool(String code, Business b) {
		HikariDataSource pool;
		synchronized (b) {
			pool = b.pool;
			b.pool = null;
		}
		if (pool != null) {
			pool.close();
			log.info("Business {}: connection pool closed", code);
		}
	}

	@Override
	public void destroy() {
		businesses.forEach(BusinessRegistry::closePool);
		housekeeping.shutdownNow();
	}

}
