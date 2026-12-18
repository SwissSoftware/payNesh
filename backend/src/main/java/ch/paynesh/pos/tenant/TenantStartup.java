package ch.paynesh.pos.tenant;

/**
 * Start-up work for one business, run after its database is migrated and before it serves requests (design D5): once
 * at start in single mode, and whenever a business is added in shared mode. Runs with the business bound, so
 * repositories reach its database. Implementations are ordered with {@link org.springframework.core.annotation.Order}.
 */
public interface TenantStartup {

	void start(Tenant tenant);

}
