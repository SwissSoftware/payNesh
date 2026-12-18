package ch.paynesh.pos.support;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.sql.DriverManager;
import java.sql.SQLException;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.context.annotation.Primary;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.AbstractMockHttpServletRequestBuilder;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

import com.jayway.jsonpath.JsonPath;

import ch.paynesh.pos.auth.LoginAddressLimit;
import ch.paynesh.pos.auth.PinService;
import ch.paynesh.pos.menu.MenuRepository;
import ch.paynesh.pos.settings.SettingsService;
import ch.paynesh.pos.staff.Role;
import ch.paynesh.pos.staff.StaffRepository;
import ch.paynesh.pos.tenant.Tenant;
import ch.paynesh.pos.tenant.TenantFilter;
import ch.paynesh.pos.tenant.TenantLifecycle;
import ch.paynesh.pos.tenant.TenantRegistry;
import ch.paynesh.pos.tenant.Tenants;

/**
 * The full application in shared mode (change shared-backend-for-hosted-businesses) with the businesses
 * {@code baeren} and {@code sonne}, each in its own PostgreSQL database, and {@code broken}, whose database cannot be
 * migrated. Requests name their business with {@link #as(String, AbstractMockHttpServletRequestBuilder)}, as Caddy does.
 */
@SpringBootTest(properties = { "pos.tenancy=shared", "pos.printing.direct=false", "pos.printing.worker-enabled=false",
		"pos.cloud-domain=paynesh.test", "pos.image-dir=target/shared-tenancy/images" })
@AutoConfigureMockMvc
@Import(SharedTenancyTest.TestBeans.class)
public abstract class SharedTenancyTest {

	@TestConfiguration(proxyBeanMethods = false)
	static class TestBeans {

		@Bean
		@Primary
		MutableClock mutableClock() {
			return new MutableClock();
		}

	}

	protected static final String BAEREN = "baeren";

	protected static final String SONNE = "sonne";

	/** Its database has a {@code staff} table already, so migration V2 fails. */
	protected static final String BROKEN = "broken";

	protected static final PostgreSQLContainer POSTGRES = new PostgreSQLContainer(
			DockerImageName.parse("postgres:17-alpine"));

	protected static final Path REGISTRY = Path.of("target/shared-tenancy/shared.json").toAbsolutePath();

	static {
		POSTGRES.start();
		for (String db : List.of(BAEREN, SONNE, BROKEN, "tanne")) {
			sql(POSTGRES.getJdbcUrl(), "CREATE DATABASE " + db);
		}
		// Migrated up to V1, then a table that V2 creates: V2 fails like a broken migration would.
		org.flywaydb.core.Flyway.configure()
			.dataSource(jdbcUrl(BROKEN), POSTGRES.getUsername(), POSTGRES.getPassword())
			.target("1")
			.load()
			.migrate();
		sql(jdbcUrl(BROKEN), "CREATE TABLE staff (x INT)");
		writeRegistry(BAEREN, SONNE, BROKEN);
	}

	@DynamicPropertySource
	static void registry(DynamicPropertyRegistry properties) {
		properties.add("pos.tenants-file", REGISTRY::toString);
	}

	@Autowired
	protected MockMvc mvc;

	@Autowired
	protected JdbcClient jdbc;

	@Autowired
	protected Tenants tenants;

	@Autowired
	protected TenantLifecycle lifecycle;

	@Autowired
	protected TenantRegistry registry;

	@Autowired
	protected StaffRepository staffRepository;

	@Autowired
	protected PinService pinService;

	@Autowired
	protected SettingsService settingsService;

	@Autowired
	protected LoginAddressLimit loginAddressLimit;

	@Autowired
	protected MenuRepository menu;

	@Autowired
	protected MutableClock clock;

	@BeforeEach
	void resetBusinesses() throws Exception {
		org.springframework.util.FileSystemUtils.deleteRecursively(Path.of("target/shared-tenancy/images"));
		writeRegistry(BAEREN, SONNE, BROKEN);
		registry.reload();
		lifecycle.awaitIdle(Duration.ofSeconds(60));
		for (String code : List.of(BAEREN, SONNE)) {
			assertThat(lifecycle.find(code).orElseThrow().state()).isEqualTo(TenantLifecycle.State.READY);
			Tenants.run(tenant(code), () -> {
				// Identities start again, so the first rows of both businesses get the same ids.
				jdbc.sql("""
						TRUNCATE idempotency_key, print_job, order_line_printer, printer, invoice_payment, invoice_vat,
						    invoice_line, invoice, invoice_counter, order_line, orders, customer, dining_table,
						    table_group, menu_item, category, session, staff RESTART IDENTITY CASCADE""").update();
				IntegrationTest.clearTables(jdbc);
				settingsService.clearCache();
			});
		}
		loginAddressLimit.reset();
		clock.reset();
	}

	protected Tenant tenant(String code) {
		return lifecycle.find(code).orElseThrow().tenant();
	}

	protected static String jdbcUrl(String database) {
		return POSTGRES.getJdbcUrl().replaceFirst("/[^/?]+(\\?|$)", "/" + database + "$1");
	}

	/** Writes the registry file with the given businesses, all in the test container. */
	protected static void writeRegistry(String... codes) {
		List<String> entries = new ArrayList<>();
		for (String code : codes) {
			entries.add(registryEntry(code, POSTGRES.getPassword()));
		}
		writeRegistryJson("{\"businesses\":[" + String.join(",", entries) + "]}");
	}

	protected static String registryEntry(String code, String password) {
		return """
				{"code":"%s","dbUrl":"%s","dbUser":"%s","dbPassword":"%s","initialLanguage":""}"""
			.formatted(code, jdbcUrl(code), POSTGRES.getUsername(), password);
	}

	protected static void writeRegistryJson(String json) {
		try {
			Files.createDirectories(REGISTRY.getParent());
			Files.writeString(REGISTRY, json);
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
	}

	protected static void sql(String url, String statement) {
		try (var connection = DriverManager.getConnection(url, POSTGRES.getUsername(), POSTGRES.getPassword());
				var st = connection.createStatement()) {
			st.execute(statement);
		}
		catch (SQLException ex) {
			throw new IllegalStateException(statement, ex);
		}
	}

	/** The request as Caddy forwards it for the subdomain of {@code code}. */
	protected static <B extends AbstractMockHttpServletRequestBuilder<B>> B as(String code, B request) {
		return request.header(TenantFilter.HEADER, code).header("Host", code + ".paynesh.test");
	}

	protected long createStaff(String code, String username, Role role, String pin) {
		return Tenants.call(tenant(code),
				() -> staffRepository.insert(username, username + " Display", role, pinService.hash(pin)));
	}

	protected String login(String code, String username, String pin) throws Exception {
		String body = mvc
			.perform(as(code, post("/auth/login")).contentType(MediaType.APPLICATION_JSON)
				.content("{\"username\":\"%s\",\"pin\":\"%s\"}".formatted(username, pin)))
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return JsonPath.read(body, "$.token");
	}

	protected <T> T in(String code, java.util.function.Supplier<T> work) {
		return Tenants.call(tenant(code), work);
	}

	/** Creates the admin "boss" with PIN 1111 at {@code code} and returns its token. */
	protected String admin(String code) throws Exception {
		createStaff(code, "boss", Role.ADMIN, "1111");
		return login(code, "boss", "1111");
	}

	/** Creates the waiter "anna" with PIN 4711 at {@code code} and returns her token. */
	protected String waiter(String code) throws Exception {
		createStaff(code, "anna", Role.WAITER, "4711");
		return login(code, "anna", "4711");
	}

	/** Adds a menu item in a new category; returns {category id, item id}. */
	protected long[] item(String code, String category, String name) {
		return in(code, () -> {
			long c = menu.insertCategory(category);
			return new long[] { c, menu.insertItem(c, name, 500, null, true, null, 81) };
		});
	}

	/** Adds the USB printer {@code name} for the category and returns {id, bridge token}. */
	protected Object[] usbPrinter(String code, String admin, String name, long categoryId) throws Exception {
		String body = mvc
			.perform(as(code, post("/admin/printers")).header(HttpHeaders.AUTHORIZATION, bearer(admin))
				.contentType(MediaType.APPLICATION_JSON)
				.content("""
						{"name":"%s","connection":"usb","printsTickets":true,"categoryIds":[%d],
						 "usb":{"vendorId":14076,"productId":32770}}""".formatted(name, categoryId)))
			.andExpect(status().isCreated())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return new Object[] { ((Number) JsonPath.read(body, "$.id")).longValue(), JsonPath.read(body, "$.bridgeToken") };
	}

	/** Sends an order of one item to table 1 and returns its id. */
	protected long sendOrder(String code, String waiter, long itemId) throws Exception {
		String body = mvc
			.perform(as(code, post("/orders")).header(HttpHeaders.AUTHORIZATION, bearer(waiter))
				.contentType(MediaType.APPLICATION_JSON)
				.content("{\"tableLabel\":\"1\",\"lines\":[{\"menuItemId\":%d,\"qty\":1}]}".formatted(itemId)))
			.andExpect(status().isCreated())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return ((Number) JsonPath.read(body, "$.id")).longValue();
	}

	protected static String bearer(String token) {
		return "Bearer " + token;
	}

	protected static Map<String, Object> read(String json) {
		return JsonPath.read(json, "$");
	}

}
