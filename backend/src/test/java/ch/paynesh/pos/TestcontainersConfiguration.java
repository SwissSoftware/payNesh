package ch.paynesh.pos;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.boot.webmvc.test.autoconfigure.MockMvcBuilderCustomizer;
import org.springframework.context.annotation.Bean;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

import ch.paynesh.pos.tenant.TenantFilter;

@TestConfiguration(proxyBeanMethods = false)
public class TestcontainersConfiguration {

	/** Code of the one business when the suite runs in shared mode (profile {@code shared-tenancy}, task 3.4). */
	public static final String SHARED_SUITE_BUSINESS = "test";

	@Bean
	@ServiceConnection
	PostgreSQLContainer postgresContainer() {
		return new PostgreSQLContainer(DockerImageName.parse("postgres:17-alpine"));
	}

	/**
	 * Shared mode: registers the test database as the one business, before the registry reads its file at start.
	 */
	@Bean
	@ConditionalOnProperty(name = "pos.tenancy", havingValue = "shared")
	String sharedSuiteRegistry(PostgreSQLContainer postgres, @Value("${pos.tenants-file}") Path file) throws IOException {
		Files.createDirectories(file.toAbsolutePath().getParent());
		Files.writeString(file, """
				{"businesses":[{"code":"%s","dbUrl":"%s","dbUser":"%s","dbPassword":"%s"}]}"""
			.formatted(SHARED_SUITE_BUSINESS, postgres.getJdbcUrl(), postgres.getUsername(), postgres.getPassword()));
		return file.toString();
	}

	/** Shared mode: every MockMvc request arrives as Caddy forwards it for the one business. */
	@Bean
	@ConditionalOnProperty(name = "pos.tenancy", havingValue = "shared")
	MockMvcBuilderCustomizer sharedSuiteBusinessHeader() {
		return builder -> builder.defaultRequest(
				org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get("/")
					.header(TenantFilter.HEADER, SHARED_SUITE_BUSINESS)
					.requestAttr(TenantFilter.FORWARDED_ATTRIBUTE, Boolean.TRUE));
	}

}
