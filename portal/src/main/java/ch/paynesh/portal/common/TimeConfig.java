package ch.paynesh.portal.common;

import java.time.Clock;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;

@Configuration
public class TimeConfig {

	/** Injected wherever "now" matters, so tests can move time forward. */
	@Bean
	Clock clock() {
		return Clock.systemUTC();
	}

	/** Off in tests, which call the scheduled methods themselves. */
	@Configuration
	@EnableScheduling
	@ConditionalOnProperty("portal.scheduling-enabled")
	static class Scheduling {

	}

}
