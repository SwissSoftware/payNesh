package ch.paynesh.pos.business;

import javax.sql.DataSource;

import org.apache.catalina.connector.Connector;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.tomcat.servlet.TomcatServletWebServerFactory;
import org.springframework.boot.web.server.WebServerFactoryCustomizer;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Conditional;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.Ordered;
import org.springframework.scheduling.annotation.EnableScheduling;

import jakarta.servlet.DispatcherType;

/** Web setup of the business context (change share-hosted-backend, design D2-D4). */
@Configuration(proxyBeanMethods = false)
class BusinessConfig {

	/** Before everything else, so that nothing but {@code /internal/**} is served on the management port. */
	@Bean
	FilterRegistrationBean<ManagementPortFilter> managementPortFilter(
			@Value("${pos.tenants.management-port:0}") int managementPort, CurrentBusiness current) {
		var registration = new FilterRegistrationBean<>(
				new ManagementPortFilter(current.multiBusiness() ? managementPort : 0));
		registration.setOrder(Ordered.HIGHEST_PRECEDENCE);
		return registration;
	}

	/** Only on a shared hosted backend: {@code pos.tenants-dir} is set. */
	@Configuration(proxyBeanMethods = false)
	@Conditional(MultiBusinessCondition.class)
	@EnableScheduling
	static class MultiBusiness {

		/** Replaces Spring Boot's data source, which then backs off. */
		@Bean
		DataSource dataSource(BusinessRegistry registry, CurrentBusiness current) {
			return new BusinessDataSource(registry, current);
		}

		/** Before Spring Security (order -100), whose authentication filter reads the session from the database. */
		@Bean
		FilterRegistrationBean<BusinessFilter> businessFilter(BusinessRegistry registry) {
			var registration = new FilterRegistrationBean<>(new BusinessFilter(registry));
			registration.setOrder(Ordered.HIGHEST_PRECEDENCE + 10);
			registration.setDispatcherTypes(DispatcherType.REQUEST, DispatcherType.ASYNC, DispatcherType.ERROR);
			return registration;
		}

		@Bean
		WebServerFactoryCustomizer<TomcatServletWebServerFactory> managementConnector(
				@Value("${pos.tenants.management-port:0}") int managementPort) {
			return factory -> {
				if (managementPort > 0) {
					var connector = new Connector();
					connector.setPort(managementPort);
					// Only from inside the container, where tenant.sh runs wget; Caddy shares the network (design D3).
					connector.setProperty("address", "127.0.0.1");
					factory.addAdditionalConnectors(connector);
				}
			};
		}

	}

}
