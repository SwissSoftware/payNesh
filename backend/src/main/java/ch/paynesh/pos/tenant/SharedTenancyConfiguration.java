package ch.paynesh.pos.tenant;

import java.nio.file.Path;

import javax.sql.DataSource;

import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Primary;

/**
 * Shared mode ({@code pos.tenancy=shared}, design D3, D4): one backend serves the businesses of
 * {@code pos.tenants-file}, each with its own database pool, migration, and image directory
 * {@code <pos.image-dir>/<code>}. Spring Boot's own {@code DataSource} backs off because of the routing one here;
 * {@link SharedTenancyEnvironment} switches off its Flyway run at start. Direct printing to network printers must be off:
 * from a shared server it would reach the server's network, not the restaurant's (design D6).
 */
@Configuration(proxyBeanMethods = false)
@ConditionalOnProperty(name = "pos.tenancy", havingValue = TenancyConfiguration.SHARED)
class SharedTenancyConfiguration {

	SharedTenancyConfiguration(@Value("${pos.printing.direct:true}") boolean directPrinting) {
		if (directPrinting) {
			throw new IllegalStateException(
					"pos.tenancy=shared needs pos.printing.direct=false (POS_PRINTING_DIRECT=false): a shared backend "
							+ "must not print to network printers");
		}
	}

	@Bean
	TenantPools tenantPools() {
		return new TenantPools();
	}

	@Bean
	@Primary
	DataSource dataSource(Tenants tenants, TenantPools pools) {
		return new TenantRoutingDataSource(tenants, pools);
	}

	@Bean
	TenantLifecycle tenantLifecycle(Tenants tenants, TenantPools pools, ObjectProvider<TenantStartup> startups,
			@Value("${pos.image-dir}") Path imageRoot,
			@Value("${spring.flyway.locations:classpath:db/migration}") String[] migrationLocations) {
		return new TenantLifecycle(tenants, pools, startups, imageRoot, migrationLocations);
	}

	@Bean
	TenantRegistry tenantRegistry(@Value("${pos.tenants-file}") Path file, TenantLifecycle lifecycle) {
		return new TenantRegistry(file, lifecycle);
	}

}
