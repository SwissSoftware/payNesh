package ch.paynesh.pos.business;

import java.util.Map;

import org.springframework.boot.EnvironmentPostProcessor;
import org.springframework.boot.SpringApplication;
import org.springframework.core.Ordered;
import org.springframework.core.env.ConfigurableEnvironment;
import org.springframework.core.env.MapPropertySource;

/**
 * Defaults of a shared hosted backend (change share-hosted-backend, design D5, D6), added after all configuration so
 * explicit settings still win:
 * <ul>
 * <li>Flyway auto-configuration off: each business's database is migrated when the business is loaded;</li>
 * <li>no SQL init scripts, which would ask the routing data source for a connection without a business;</li>
 * <li>bridge claim expiry every 10 s instead of every second, for all businesses in one loop.</li>
 * </ul>
 */
public class MultiBusinessEnvironment implements EnvironmentPostProcessor, Ordered {

	@Override
	public void postProcessEnvironment(ConfigurableEnvironment environment, SpringApplication application) {
		if (!MultiBusinessCondition.enabled(environment.getProperty(MultiBusinessCondition.PROPERTY))) {
			return;
		}
		environment.getPropertySources()
			.addLast(new MapPropertySource("multiBusinessDefaults",
					Map.of("spring.flyway.enabled", "false", "spring.sql.init.mode", "never",
							"pos.printing.bridge-expiry-interval", "10s")));
	}

	@Override
	public int getOrder() {
		return Ordered.LOWEST_PRECEDENCE;
	}

}
