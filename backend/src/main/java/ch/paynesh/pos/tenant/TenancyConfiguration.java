package ch.paynesh.pos.tenant;

import java.nio.file.Path;
import java.util.List;

import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.SmartInitializingSingleton;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Import;
import org.springframework.core.Ordered;
import org.springframework.core.task.TaskDecorator;

import jakarta.servlet.DispatcherType;

/**
 * The business of requests and jobs (change shared-backend-for-hosted-businesses, design D3). {@code pos.tenancy}
 * selects the mode:
 * <ul>
 * <li>{@code single} (default; on-site and dedicated hosted backends): one implicit business from
 * {@code pos.business-code}, {@code pos.image-dir}, and {@code pos.initial-language}; Spring Boot's {@code DataSource}
 * and Flyway as before; the {@link TenantStartup} work runs once at start.</li>
 * <li>{@code shared}: the businesses of {@code pos.tenants-file}; see {@link SharedTenancyConfiguration}.</li>
 * </ul>
 * This is the only place that reads those three properties.
 */
@Configuration(proxyBeanMethods = false)
@Import(SharedTenancyConfiguration.class)
public class TenancyConfiguration {

	public static final String SINGLE = "single";

	public static final String SHARED = "shared";

	@Bean
	Tenants tenants(@Value("${pos.tenancy:single}") String mode, @Value("${pos.business-code:}") String businessCode,
			@Value("${pos.image-dir}") Path imageDir, @Value("${pos.initial-language:}") String initialLanguage) {
		return switch (mode) {
			case SINGLE -> Tenants.single(new Tenant(businessCode, imageDir.toAbsolutePath(), initialLanguage));
			case SHARED -> Tenants.shared();
			default -> throw new IllegalStateException(
					"pos.tenancy must be '" + SINGLE + "' or '" + SHARED + "', not '" + mode + "'");
		};
	}

	@Bean
	FilterRegistrationBean<TenantFilter> tenantFilter(Tenants tenants, ObjectProvider<TenantLifecycle> lifecycle) {
		var registration = new FilterRegistrationBean<>(new TenantFilter(tenants, lifecycle.getIfAvailable()));
		// Before Spring Security (order -100) and with it the token, bridge, and idempotency filters.
		registration.setOrder(Ordered.HIGHEST_PRECEDENCE + 10);
		registration.setDispatcherTypes(DispatcherType.REQUEST, DispatcherType.ASYNC, DispatcherType.ERROR);
		return registration;
	}

	/** Carries the business into Spring's task executors (design D6). */
	@Bean
	TaskDecorator tenantTaskDecorator() {
		return Tenants::wrap;
	}

	@Configuration(proxyBeanMethods = false)
	@ConditionalOnProperty(name = "pos.tenancy", havingValue = SINGLE, matchIfMissing = true)
	static class Single {

		@Bean
		TenantDirectory singleTenantDirectory(Tenants tenants) {
			List<Tenant> one = List.of(tenants.current());
			return () -> one;
		}

		/**
		 * Runs the start-up work of the one business after all beans exist and before schedulers start, where the
		 * print worker's {@code @PostConstruct} and the admin seeder's {@code ApplicationRunner} used to run.
		 */
		@Bean
		SmartInitializingSingleton singleTenantStartup(Tenants tenants, ObjectProvider<TenantStartup> startups) {
			return () -> {
				Tenant tenant = tenants.current();
				Tenants.run(tenant, () -> startups.orderedStream().forEach(startup -> startup.start(tenant)));
			};
		}

	}

}
