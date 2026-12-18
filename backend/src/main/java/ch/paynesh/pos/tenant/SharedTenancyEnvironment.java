package ch.paynesh.pos.tenant;

import java.util.Map;

import org.springframework.boot.EnvironmentPostProcessor;
import org.springframework.boot.SpringApplication;
import org.springframework.core.env.ConfigurableEnvironment;
import org.springframework.core.env.MapPropertySource;

/**
 * In shared mode, switches off what Spring Boot does with "the" database at start (design D3): the Flyway migration
 * (each business is migrated when it is loaded) and SQL script initialization.
 */
public class SharedTenancyEnvironment implements EnvironmentPostProcessor {

	@Override
	public void postProcessEnvironment(ConfigurableEnvironment environment, SpringApplication application) {
		if (TenancyConfiguration.SHARED.equals(environment.getProperty("pos.tenancy"))) {
			environment.getPropertySources()
				.addFirst(new MapPropertySource("sharedTenancy",
						Map.of("spring.flyway.enabled", "false", "spring.sql.init.mode", "never")));
		}
	}

}
