package ch.paynesh.pos.qr;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.openpdf.text.pdf.PdfReader;
import org.openpdf.text.pdf.parser.PdfTextExtractor;
import org.springframework.http.MediaType;

import com.jayway.jsonpath.JsonPath;

import ch.paynesh.pos.support.FakePaymentProvider;
import ch.paynesh.pos.support.IntegrationTest;

/**
 * Spec table-management, "Table QR token", "Regenerate a table's QR code", "Table QR codes PDF"; spec self-ordering,
 * "Business QR code"; change self-ordering, task 6.2.
 */
class QrCodeAdminTest extends IntegrationTest {

	private String admin;

	@BeforeEach
	void setUp() throws Exception {
		jdbc.sql("""
				UPDATE installation_settings SET feature_self_ordering = TRUE, business_name = 'Sonne',
				    payment_provider = 'payrexx', payment_instance = 'sonne', payment_secret = ?, guest_token = 'biztok'""")
			.param(FakePaymentProvider.GOOD_SECRET)
			.update();
		settingsService.clearCache();
		admin = adminToken();
	}

	private long createTable(String number, String name, boolean active) throws Exception {
		String body = mvc
			.perform(post("/admin/tables").header("Authorization", bearer(admin))
				.contentType(MediaType.APPLICATION_JSON)
				.content(json("number", number, "name", name, "active", active)))
			.andExpect(status().isCreated())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return ((Number) JsonPath.read(body, "$.id")).longValue();
	}

	private String token(long tableId) {
		return jdbc.sql("SELECT qr_token FROM dining_table WHERE id = ?").param(tableId).query(String.class).single();
	}

	private String entryState(String token) throws Exception {
		return JsonPath.read(mvc.perform(get("/guest/entry/" + token)).andReturn().getResponse().getContentAsString(),
				"$.state");
	}

	/**
	 * The request as Tomcat passes it on behind Caddy: with {@code forward-headers-strategy: native}, the valve has
	 * already applied X-Forwarded-Host and X-Forwarded-Proto, which MockMvc does not run.
	 */
	private static org.springframework.mock.web.MockHttpServletRequest tenantHost(
			org.springframework.mock.web.MockHttpServletRequest request) {
		request.setScheme("https");
		request.setServerName("sonne.paynesh.ch");
		request.setServerPort(443);
		request.setSecure(true);
		return request;
	}

	private void features(String set) {
		jdbc.sql("UPDATE installation_settings SET " + set).update();
		settingsService.clearCache();
	}

	/** Scenario "New table". */
	@Test
	void newTableGetsItsOwnToken() throws Exception {
		long t12 = createTable("12", null, true);
		long t13 = createTable("13", null, true);

		assertThat(token(t12)).hasSize(22).matches("[A-Za-z0-9_-]+").isNotEqualTo(token(t13));
		assertThat(entryState(token(t12))).isEqualTo("ok");
	}

	/** Scenario "Renumbering keeps the QR code". */
	@Test
	void renumberingKeepsTheQrCode() throws Exception {
		long id = createTable("12", null, true);
		String before = token(id);

		mvc.perform(put("/admin/tables/" + id).header("Authorization", bearer(admin))
			.contentType(MediaType.APPLICATION_JSON)
			.content(json("number", "14", "active", true))).andExpect(status().isOk());

		assertThat(token(id)).isEqualTo(before);
		mvc.perform(get("/guest/entry/" + before)).andExpect(jsonPath("$.table.number").value("14"));
	}

	/** Scenario "Stolen QR card". */
	@Test
	void regeneratingReplacesTheToken() throws Exception {
		long id = createTable("12", null, true);
		String old = token(id);

		mvc.perform(post("/admin/tables/" + id + "/qr-token").header("Authorization", bearer(admin)))
			.andExpect(status().isNoContent());

		assertThat(entryState(old)).isEqualTo("invalid_code");
		assertThat(entryState(token(id))).isEqualTo("ok");
	}

	/** Scenario "Waiter cannot regenerate". */
	@Test
	void waiterCannotRegenerate() throws Exception {
		long id = createTable("12", null, true);
		String old = token(id);

		mvc.perform(post("/admin/tables/" + id + "/qr-token").header("Authorization", bearer(waiterToken())))
			.andExpect(status().isForbidden());

		assertThat(token(id)).isEqualTo(old);
	}

	@Test
	void regeneratingAnUnknownTableIsNotFound() throws Exception {
		mvc.perform(post("/admin/tables/9999/qr-token").header("Authorization", bearer(admin)))
			.andExpect(status().isNotFound());
	}

	/** Scenario "Print table cards". */
	@Test
	void tableCardsOfActiveTables() throws Exception {
		long t2 = createTable("2", null, true);
		long t10 = createTable("10", "Window", true);
		createTable("3", null, false);

		byte[] pdf = mvc
			.perform(get("/admin/tables/qr-codes.pdf").header("Authorization", bearer(admin))
				.with(QrCodeAdminTest::tenantHost))
			.andExpect(status().isOk())
			.andExpect(header().string("Content-Type", "application/pdf"))
			.andExpect(header().string("Content-Disposition",
					org.hamcrest.Matchers.containsString("Table-QR-codes.pdf")))
			.andReturn()
			.getResponse()
			.getContentAsByteArray();

		assertThat(PdfQrCodes.read(pdf, 1)).containsExactly("https://sonne.paynesh.ch/order/?t=" + token(t2),
				"https://sonne.paynesh.ch/order/?t=" + token(t10));
		String text = new PdfTextExtractor(new PdfReader(pdf)).getTextFromPage(1);
		assertThat(text).contains("Table 2", "Table 10", "Window", "Sonne", "Scan, order and pay at your table")
			.doesNotContain("Table 3");
	}

	/** Scenario "Self-ordering off". */
	@Test
	void selfOrderingOffRejectsTheCards() throws Exception {
		long id = createTable("12", null, true);
		features("feature_self_ordering = FALSE");

		mvc.perform(get("/admin/tables/qr-codes.pdf").header("Authorization", bearer(admin)))
			.andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("feature_disabled"));
		mvc.perform(post("/admin/tables/" + id + "/qr-token").header("Authorization", bearer(admin)))
			.andExpect(status().isConflict());
		mvc.perform(get("/admin/self-ordering/qr-code.pdf").header("Authorization", bearer(admin)))
			.andExpect(status().isConflict());
	}

	/** Scenario "Download the counter card". */
	@Test
	void counterCardWithoutTables() throws Exception {
		features("feature_tables = FALSE, feature_stations = FALSE");

		byte[] pdf = mvc
			.perform(get("/admin/self-ordering/qr-code.pdf").header("Authorization", bearer(admin))
				.with(QrCodeAdminTest::tenantHost))
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsByteArray();

		assertThat(PdfQrCodes.read(pdf, 1)).isEqualTo(List.of("https://sonne.paynesh.ch/order/?t=biztok"));
		assertThat(new PdfTextExtractor(new PdfReader(pdf)).getTextFromPage(1)).contains("Sonne",
				"pick up at the counter");
		assertThat(entryState("biztok")).isEqualTo("ok");
	}

	/** Scenario "Tables on". */
	@Test
	void counterCardIsRejectedWhileTablesAreOn() throws Exception {
		mvc.perform(get("/admin/self-ordering/qr-code.pdf").header("Authorization", bearer(admin)))
			.andExpect(status().isConflict())
			.andExpect(jsonPath("$.detail").value("While tables are on, guests order through the table QR codes"));
	}

	@Test
	void monitorAddressWithoutTables() throws Exception {
		mvc.perform(get("/admin/self-ordering/monitor").header("Authorization", bearer(admin)))
			.andExpect(status().isConflict());
		features("feature_tables = FALSE, feature_stations = FALSE");

		mvc.perform(get("/admin/self-ordering/monitor").header("Authorization", bearer(admin))
			.with(QrCodeAdminTest::tenantHost))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.url").value("https://sonne.paynesh.ch/order/?t=biztok&monitor=1"));
	}

	@Test
	void waiterCannotDownloadCards() throws Exception {
		mvc.perform(get("/admin/tables/qr-codes.pdf").header("Authorization", bearer(waiterToken())))
			.andExpect(status().isForbidden());
	}

}
