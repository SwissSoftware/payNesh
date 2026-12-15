package ch.paynesh.portal.support;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;

import java.util.List;
import java.util.regex.Pattern;

import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.MockMvcPrint;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.context.annotation.Primary;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import ch.paynesh.portal.TestcontainersConfiguration;
import ch.paynesh.portal.common.AddressLimit;
import ch.paynesh.portal.mail.OutboxSender;
import ch.paynesh.portal.support.FakeSmtpServer.Received;

/** The whole service with PostgreSQL, a fake SMTP server, a controllable clock, and no scheduler. */
@SpringBootTest(properties = { "portal.scheduling-enabled=false", "portal.domain=paynesh.test",
		"portal.secret=0123456789abcdef0123456789abcdef", "portal.operator-email=operator@paynesh.test",
		"portal.mail-from=paynesh <noreply@paynesh.test>", "portal.terms-url=https://paynesh.test/terms",
		"portal.privacy-url=https://paynesh.test/privacy", "portal.terms-version=2027-01", "spring.mail.host=localhost",
		"spring.mail.properties[mail.smtp.auth]=false", "spring.mail.properties[mail.smtp.starttls.required]=false" })
@AutoConfigureMockMvc(print = MockMvcPrint.NONE) // it would print PINs where a test looks for them in the log
@Import({ TestcontainersConfiguration.class, PortalTest.TestBeans.class })
public abstract class PortalTest {

	protected static final FakeSmtpServer smtp = new FakeSmtpServer();

	@DynamicPropertySource
	static void smtpPort(DynamicPropertyRegistry registry) {
		registry.add("spring.mail.port", smtp::port);
	}

	@TestConfiguration(proxyBeanMethods = false)
	static class TestBeans {

		@Bean
		@Primary
		MutableClock mutableClock() {
			return new MutableClock();
		}

	}

	@Autowired
	protected MockMvc mvc;

	@Autowired
	protected JdbcClient jdbc;

	@Autowired
	protected MutableClock clock;

	@Autowired
	protected AddressLimit limit;

	@Autowired
	protected OutboxSender sender;

	@BeforeEach
	void resetState() {
		for (String table : List.of("outbox", "licence_request", "hosted_business", "known_code", "registration")) {
			jdbc.sql("DELETE FROM " + table).update();
		}
		clock.reset();
		limit.reset();
		smtp.reset();
	}

	/** A complete registration form for {@code code} and {@code email}; single parameters can be replaced. */
	protected static MockHttpServletRequestBuilder form(String code, String email, String... replaced) {
		var values = new java.util.LinkedHashMap<String, String>();
		values.put("businessName", "Restaurant Bären");
		values.put("code", code);
		values.put("contactName", "Anna Müller");
		values.put("email", email);
		values.put("phone", "+41 31 000 00 00");
		values.put("language", "de");
		values.put("lang", "de");
		values.put("accept", "yes");
		for (int i = 0; i < replaced.length; i += 2) {
			values.put(replaced[i], replaced[i + 1]);
		}
		var request = post("/register");
		values.forEach((name, value) -> {
			if (value != null) {
				request.param(name, value);
			}
		});
		return request;
	}

	protected ResultActions page(String path) throws Exception {
		return mvc.perform(get(java.net.URI.create(path)));
	}

	protected static String html(ResultActions result) throws Exception {
		return result.andReturn().getResponse().getContentAsString(java.nio.charset.StandardCharsets.UTF_8);
	}

	/** Sends what is due and returns everything received so far. */
	protected List<Received> mails() {
		sender.sendDue();
		return smtp.received();
	}

	/** Registers and returns the path of the confirmation link from the e-mail. */
	protected String registered(String code, String email, String... replaced) throws Exception {
		assertThat(html(mvc.perform(form(code, email, replaced)))).doesNotContain("class=\"error\"");
		return linkIn(mails().getLast());
	}

	protected static String linkIn(Received mail) {
		var matcher = Pattern.compile("^https://paynesh\\.test(/\\S+)$", Pattern.MULTILINE).matcher(mail.text());
		assertThat(matcher.find()).as(mail.text()).isTrue();
		return matcher.group(1);
	}

	/** Registers and confirms with the PIN 482913; returns the path of the link, which then shows the progress. */
	protected String confirmed(String code, String email, String... replaced) throws Exception {
		String link = registered(code, email, replaced);
		mvc.perform(post("/confirm").param("t", param(link, "t"))
			.param("lang", "de")
			.param("pin", "482913")
			.param("pinRepeat", "482913"));
		assertThat(stateOf(code)).isEqualTo("confirmed");
		return link;
	}

	/** What signup.sh does after creating the installation. */
	protected void ready(String code, String lastDay) {
		mirror(code, "trial", lastDay, "active");
		jdbc.sql("UPDATE registration SET status = 'ready', pin_hash = NULL, ready_at = now() WHERE code = ?")
			.param(code)
			.update();
	}

	/** What signup.sh does with every business on each run. */
	protected void mirror(String code, String plan, String lastDay, String state) {
		jdbc.sql("""
				INSERT INTO hosted_business (code, plan, valid_until, state) VALUES (?, ?, ?::date, ?)
				ON CONFLICT (code) DO UPDATE SET plan = excluded.plan, valid_until = excluded.valid_until,
				    state = excluded.state""").params(code, plan, lastDay, state).update();
	}

	protected String stateOf(String code) {
		return jdbc.sql("SELECT status FROM registration WHERE code = ?").param(code).query(String.class).single();
	}

	protected static String param(String link, String name) {
		return org.springframework.web.util.UriComponentsBuilder.fromUriString(link)
			.build()
			.getQueryParams()
			.getFirst(name);
	}

}
