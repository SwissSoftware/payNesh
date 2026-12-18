package ch.paynesh.pos.tenant;

import java.util.Map;

import javax.sql.DataSource;

import org.springframework.jdbc.datasource.lookup.AbstractRoutingDataSource;

/**
 * The {@code DataSource} of the shared backend (design D3): every connection comes from the pool of the business bound
 * to the thread. There is no default: without a business, or for a business without a pool, it throws, so a request
 * never reaches the wrong database.
 */
public class TenantRoutingDataSource extends AbstractRoutingDataSource {

	private final Tenants tenants;

	private final TenantPools pools;

	public TenantRoutingDataSource(Tenants tenants, TenantPools pools) {
		this.tenants = tenants;
		this.pools = pools;
		setTargetDataSources(Map.of());
		setLenientFallback(false);
	}

	@Override
	protected Object determineCurrentLookupKey() {
		return tenants.current().code();
	}

	@Override
	protected DataSource determineTargetDataSource() {
		String code = tenants.current().code();
		DataSource pool = pools.get(code);
		if (pool == null) {
			throw new IllegalStateException("business " + code + " has no database connection");
		}
		return pool;
	}

}
