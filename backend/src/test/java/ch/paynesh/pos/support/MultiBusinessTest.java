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
import java.util.function.Supplier;

import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.context.bean.override.convention.TestBean;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.request.RequestPostProcessor;
import org.testcontainers.postgresql.PostgreSQLContainer;
import org.testcontainers.utility.DockerImageName;

import com.jayway.jsonpath.JsonPath;

import ch.paynesh.pos.auth.LoginAddressLimit;
import ch.paynesh.pos.auth.PinService;
import ch.paynesh.pos.business.BusinessContext;
import ch.paynesh.pos.business.BusinessLifecycle;
import ch.paynesh.pos.business.BusinessRegistry;
import ch.paynesh.pos.guest.GuestAddressLimit;
import ch.paynesh.pos.settings.SettingsService;
import ch.paynesh.pos.staff.Role;
import ch.paynesh.pos.staff.StaffRepository;

/**
 * One shared hosted backend for the businesses {@code baeren} and {@code sonne} (change share-hosted-backend): one
 * PostgreSQL container with a database and role per business, as tenant.sh creates them, and a registry directory with
 * their {@code tenants/<code>.env}. Requests choose the business with {@link #at(String)}, as Caddy does.
 */
@SpringBootTest(properties = { "pos.printing.worker-enabled=false", "pos.guest.jobs-enabled=false",
		"pos.tenants.reload-interval=1h", "pos.tenants.retry-after=1s", "pos.tenants.management-port="
				+ MultiBusinessTest.MANAGEMENT_PORT, "pos.hosted=true", "pos.printing.direct=false",
		// Fixed paths, not @DynamicPropertySource: the defaults of a shared backend are set from pos.tenants-dir
		// while the environment is prepared, as with POS_TENANTS_DIR in production.
		"pos.tenants-dir=" + MultiBusinessTest.TENANTS_DIR, "pos.image-dir=" + MultiBusinessTest.IMAGES_DIR })
@AutoConfigureMockMvc
@Import(IntegrationTest.TestBeans.class)
public abstract class MultiBusinessTest {

	public static final String BAEREN = "baeren";

	public static final String SONNE = "sonne";

	public static final int MANAGEMENT_PORT = 18091;

	static final String TENANTS_DIR = "target/test-tenants";

	static final String IMAGES_DIR = "target/test-images-multi";

	protected static final PostgreSQLContainer PG = new PostgreSQLContainer(
			DockerImageName.parse("postgres:17-alpine"));

	protected static final Path TENANTS;

	protected static final Path IMAGES;

	static {
		PG.start();
		try {
			TENANTS = Files.createDirectories(Path.of(TENANTS_DIR));
			IMAGES = Files.createDirectories(Path.of(IMAGES_DIR));
			try (var old = Files.list(TENANTS)) {
				for (Path file : old.toList()) {
					Files.delete(file);
				}
			}
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
		createDatabase(BAEREN);
		createDatabase(SONNE);
		writeTenant(BAEREN, "active", "");
		writeTenant(SONNE, "active", "");
	}

	@DynamicPropertySource
	static void businesses(DynamicPropertyRegistry registry) {
		registry.add("pos.tenants.db-url", () -> "jdbc:postgresql://" + PG.getHost() + ":" + PG.getMappedPort(5432) + "/");
	}

	@Autowired
	protected MockMvc mvc;

	@Autowired
	protected JdbcClient jdbc;

	@Autowired
	protected BusinessLifecycle lifecycle;

	@Autowired
	protected BusinessRegistry registry;

	@Autowired
	protected MutableClock clock;

	@Autowired
	protected StaffRepository staffRepository;

	@Autowired
	protected PinService pinService;

	@Autowired
	protected SettingsService settingsService;

	@Autowired
	protected LoginAddressLimit loginAddressLimit;

	@Autowired
	protected GuestAddressLimit guestAddressLimit;

	@TestBean(name = "payrexxProvider", methodName = "ch.paynesh.pos.support.FakePaymentProvider#create")
	private ch.paynesh.pos.payment.PayrexxProvider payrexx;

	protected FakePaymentProvider payments;

	@BeforeEach
	void resetBusinesses() throws Exception {
		writeTenant(BAEREN, "active", "");
		writeTenant(SONNE, "active", "");
		reloadAndWait();
		for (String code : new String[] { BAEREN, SONNE }) {
			inBusiness(code, () -> IntegrationTest.clearTables(jdbc));
		}
		settingsService.clearCache();
		loginAddressLimit.reset();
		guestAddressLimit.reset();
		clock.reset();
		payments = (FakePaymentProvider) payrexx;
		payments.reset();
	}

	/** Reads the registry again, as tenant.sh does after each change, and waits for the migrations. */
	protected void reloadAndWait() throws InterruptedException {
		lifecycle.reload();
		assertThat(lifecycle.awaitMigrations(Duration.ofSeconds(60))).isTrue();
	}

	/** Sends the request to {@code <code>.<domain>}: Caddy sets this header from the subdomain. */
	protected static RequestPostProcessor at(String code) {
		return request -> {
			request.addHeader("X-Pos-Business", code);
			return request;
		};
	}

	/** The request arrives on the management port. */
	protected static RequestPostProcessor managementPort() {
		return request -> {
			request.setLocalPort(MANAGEMENT_PORT);
			return request;
		};
	}

	protected static RequestPostProcessor bearer(String token) {
		return request -> {
			request.addHeader("Authorization", "Bearer " + token);
			return request;
		};
	}

	protected <T> T in(String code, Supplier<T> work) {
		return BusinessContext.get(code, work);
	}

	protected void inBusiness(String code, Runnable work) {
		BusinessContext.run(code, work);
	}

	protected long createStaff(String code, String username, Role role, String pin) {
		return in(code, () -> staffRepository.insert(username, username + " Display", role, pinService.hash(pin)));
	}

	protected String login(String code, String username, String pin) throws Exception {
		String body = mvc
			.perform(post("/auth/login").with(at(code))
				.contentType(MediaType.APPLICATION_JSON)
				.content(json("username", username, "pin", pin)))
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return JsonPath.read(body, "$.token");
	}

	protected String adminToken(String code) throws Exception {
		createStaff(code, "boss", Role.ADMIN, "1111");
		return login(code, "boss", "1111");
	}

	protected String waiterToken(String code) throws Exception {
		createStaff(code, "anna", Role.WAITER, "4711");
		return login(code, "anna", "4711");
	}

	/** Builds a flat JSON object from key/value pairs, like {@code IntegrationTest.json}. */
	protected static String json(Object... keyValues) {
		var sb = new StringBuilder("{");
		for (int i = 0; i < keyValues.length; i += 2) {
			if (i > 0) {
				sb.append(',');
			}
			Object v = keyValues[i + 1];
			sb.append('"').append(keyValues[i]).append("\":");
			sb.append(v == null || v instanceof Boolean || v instanceof Number ? String.valueOf(v) : "\"" + v + "\"");
		}
		return sb.append('}').toString();
	}

	/** Runs SQL as the PostgreSQL superuser in database {@code database}, e.g. to break or stop a business. */
	public static void superuser(String database, String... statements) {
		String url = "jdbc:postgresql://" + PG.getHost() + ":" + PG.getMappedPort(5432) + "/" + database;
		try (var connection = DriverManager.getConnection(url, PG.getUsername(), PG.getPassword());
				var statement = connection.createStatement()) {
			for (String sql : statements) {
				statement.execute(sql);
			}
		}
		catch (SQLException ex) {
			throw new IllegalStateException(ex);
		}
	}

	/** Role and database {@code pos_<code>}, as tenant.sh create makes them; an old one is dropped first. */
	public static void createDatabase(String code) {
		String role = "pos_" + code.replace('-', '_');
		superuser(PG.getDatabaseName(), "DROP DATABASE IF EXISTS " + role + " WITH (FORCE)",
				"DROP ROLE IF EXISTS " + role, "CREATE ROLE " + role + " LOGIN PASSWORD 'pw-" + code + "'",
				"CREATE DATABASE " + role + " OWNER " + role);
	}

	/** Writes {@code tenants/<code>.env} as tenant.sh does. */
	public static void writeTenant(String code, String state, String language) {
		try {
			Files.writeString(TENANTS.resolve(code + ".env"), """
					POS_TENANT_CODE=%s
					POS_TENANT_NAME="%s"
					POS_TENANT_STATE=%s
					POS_DB_PASSWORD=pw-%s
					POS_INITIAL_LANGUAGE=%s
					POS_TRIAL_DAYS=
					POS_ADMIN_PIN_CHOSEN=false
					""".formatted(code, code, state, code, language));
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
	}

	public static void removeTenant(String code) {
		try {
			Files.deleteIfExists(TENANTS.resolve(code + ".env"));
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
	}

	/** Stops or allows new connections to a business's database, and ends the open ones. */
	protected static void acceptConnections(String code, boolean accept) {
		String db = "pos_" + code;
		superuser(PG.getDatabaseName(), "ALTER DATABASE " + db + " ALLOW_CONNECTIONS " + accept,
				"SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '" + db + "'");
	}

}
