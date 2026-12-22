package ch.paynesh.pos.business;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;

import org.flywaydb.core.Flyway;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.DisposableBean;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Conditional;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.business.BusinessRegistry.Migration;

/**
 * Loads the businesses of a shared hosted backend (change share-hosted-backend, design D3, D5): reads the registry at
 * startup, every {@code pos.tenants.reload-interval} and on {@code POST /internal/businesses/reload}. Every running
 * business whose database is not migrated yet, or whose migration failed, is migrated in a small thread pool
 * ({@code POS_MIGRATION_THREADS}); then the {@link BusinessStartup} work runs for it. Only after that is the business
 * served. A failed migration makes only that business unavailable.
 */
@Component
@Conditional(MultiBusinessCondition.class)
public class BusinessLifecycle implements DisposableBean {

	private static final Logger log = LoggerFactory.getLogger(BusinessLifecycle.class);

	private final BusinessRegistry registry;

	private final PerBusinessState state;

	private final ObjectProvider<BusinessStartup> startups;

	private final String[] locations;

	private final ExecutorService migrations;

	public BusinessLifecycle(BusinessRegistry registry, PerBusinessState state,
			ObjectProvider<BusinessStartup> startups,
			@Value("${spring.flyway.locations:classpath:db/migration}") String[] locations,
			@Value("${pos.tenants.migration-threads:4}") int threads) {
		this.registry = registry;
		this.state = state;
		this.startups = startups;
		this.locations = locations;
		AtomicInteger number = new AtomicInteger();
		this.migrations = Executors.newFixedThreadPool(Math.max(1, threads), r -> {
			Thread t = new Thread(r, "migrate-" + number.incrementAndGet());
			t.setDaemon(true);
			return t;
		});
	}

	/** Also the first load at startup: a fixed delay without initial delay runs as soon as the context is ready. */
	@Scheduled(fixedDelayString = "${pos.tenants.reload-interval:60s}")
	void periodicReload() {
		try {
			reload();
		}
		catch (RuntimeException ex) {
			log.error("Reading the business registry failed; keeping the businesses as they are", ex);
		}
	}

	/** Reads the registry and starts the migrations it needs; does not wait for them. */
	public synchronized void reload() {
		BusinessRegistry.Changes changes = registry.reload();
		changes.stopped().forEach(state::drop);
		for (String code : changes.toMigrate()) {
			registry.migration(code, Migration.RUNNING, null);
			migrations.submit(() -> migrate(code));
		}
	}

	/** Waits until no migration runs any more; for tests and tools. False on timeout. */
	public boolean awaitMigrations(Duration timeout) throws InterruptedException {
		Instant end = Instant.now().plus(timeout);
		while (registry.list().stream().anyMatch(b -> b.migration().equals("running"))) {
			if (Instant.now().isAfter(end)) {
				return false;
			}
			Thread.sleep(50);
		}
		return true;
	}

	private void migrate(String code) {
		try {
			BusinessContext.call(code, () -> {
				Flyway.configure().dataSource(registry.dataSource(code)).locations(locations).load().migrate();
				String language = registry.initialLanguage(code);
				List<BusinessStartup> all = startups.orderedStream().toList();
				for (BusinessStartup startup : all) {
					startup.businessStarted(code, language);
				}
				return null;
			});
			registry.migration(code, Migration.DONE, null);
			log.info("Business {}: database migrated, now served", code);
		}
		catch (Exception ex) {
			String message = ex.getMessage() == null ? ex.getClass().getSimpleName() : ex.getMessage();
			registry.migration(code, Migration.FAILED, firstLine(message));
			log.error("Business {}: migration failed; the business is not available", code, ex);
		}
	}

	private static String firstLine(String message) {
		String line = message.strip().lines().findFirst().orElse("");
		return line.length() > 300 ? line.substring(0, 300) : line;
	}

	@Override
	public void destroy() {
		migrations.shutdownNow();
	}

}
