package ch.paynesh.pos.tenant;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

import com.zaxxer.hikari.HikariConfig;
import com.zaxxer.hikari.HikariDataSource;

/**
 * One small connection pool per business of the shared backend (design D3): at most 4 connections, none while idle,
 * so that many businesses fit into PostgreSQL's {@code max_connections}.
 */
public class TenantPools {

	static final int MAX_POOL_SIZE = 4;

	static final long IDLE_TIMEOUT_MS = 120_000;

	static final long CONNECTION_TIMEOUT_MS = 5_000;

	private final Map<String, HikariDataSource> pools = new ConcurrentHashMap<>();

	/** The pool of {@code code}, or null when the business has none (not loaded, failed, or removed). */
	public HikariDataSource get(String code) {
		return pools.get(code);
	}

	HikariDataSource open(TenantRegistry.Entry entry) {
		var config = new HikariConfig();
		config.setPoolName("pos-" + entry.code());
		config.setJdbcUrl(entry.dbUrl());
		config.setUsername(entry.dbUser());
		config.setPassword(entry.dbPassword());
		config.setMaximumPoolSize(MAX_POOL_SIZE);
		config.setMinimumIdle(0);
		config.setIdleTimeout(IDLE_TIMEOUT_MS);
		config.setConnectionTimeout(CONNECTION_TIMEOUT_MS);
		// Do not connect here; the migration that follows reports an unreachable database with the business code.
		config.setInitializationFailTimeout(-1);
		var pool = new HikariDataSource(config);
		HikariDataSource previous = pools.put(entry.code(), pool);
		if (previous != null) {
			previous.close();
		}
		return pool;
	}

	void close(String code) {
		HikariDataSource pool = pools.remove(code);
		if (pool != null) {
			pool.close();
		}
	}

	void closeAll() {
		pools.keySet().forEach(this::close);
	}

}
