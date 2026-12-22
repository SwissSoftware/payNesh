package ch.paynesh.pos.business;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.containsInAnyOrder;
import static org.hamcrest.Matchers.empty;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.nio.file.Files;
import java.time.LocalDate;
import java.util.EnumSet;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.concurrent.atomic.AtomicInteger;

import org.junit.jupiter.api.Test;
import org.openpdf.text.pdf.PdfReader;
import org.openpdf.text.pdf.parser.PdfTextExtractor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import com.jayway.jsonpath.JsonPath;

import ch.paynesh.pos.menu.MenuRepository;
import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.settings.SettingsService;
import ch.paynesh.pos.settings.Template;
import ch.paynesh.pos.staff.Role;
import ch.paynesh.pos.support.FakePaymentProvider;
import ch.paynesh.pos.support.MultiBusinessTest;
import ch.paynesh.pos.support.TestImages;
import ch.paynesh.pos.table.TableRepository;

/**
 * Two businesses in one backend (change share-hosted-backend, task 3.5; also 3.1-3.3): every scenario of "One isolated
 * installation per business" and "Failure of one business's database is contained" (spec hosted-installations), and
 * one call per controller area that must read or change only the requesting business.
 */
class BusinessIsolationTest extends MultiBusinessTest {

	@Autowired
	MenuRepository menu;

	@Autowired
	TableRepository tables;

	private ResultActions as(String code, String token, MockHttpServletRequestBuilder request) throws Exception {
		return mvc.perform(request.with(at(code)).with(bearer(token)));
	}

	private ResultActions postJson(String code, String token, String path, String body) throws Exception {
		return as(code, token, post(path).contentType(MediaType.APPLICATION_JSON).content(body));
	}

	private long count(String code, String table) {
		return in(code, () -> jdbc.sql("SELECT count(*) FROM " + table).query(Long.class).single());
	}

	private static long id(ResultActions result) throws Exception {
		return ((Number) JsonPath.read(result.andReturn().getResponse().getContentAsString(), "$.id")).longValue();
	}

	private long item(String code, String category, String name, int priceRappen) {
		return in(code, () -> menu.insertItem(menu.insertCategory(category), name, priceRappen, null, true, null, 81));
	}

	private static String order(String table, long itemId) {
		return "{\"tableLabel\":\"" + table + "\",\"lines\":[{\"menuItemId\":" + itemId + ",\"qty\":1}]}";
	}

	// --- Requirement: One isolated installation per business

	/** Scenario "Data stays with its business". */
	@Test
	void adminSeesOnlyTheDataOfTheirBusiness() throws Exception {
		String baeren = adminToken(BAEREN);
		String sonne = adminToken(SONNE);
		createStaff(BAEREN, "kurt", Role.WAITER, "1234");
		long beer = item(BAEREN, "Bier", "Lager", 600);
		inBusiness(BAEREN, () -> tables.insert("7", "Fenster", true, null));
		postJson(BAEREN, baeren, "/orders", order("7", beer)).andExpect(status().isCreated());

		as(BAEREN, baeren, get("/admin/staff")).andExpect(jsonPath("$[*].username", containsInAnyOrder("boss", "kurt")));
		as(SONNE, sonne, get("/admin/staff")).andExpect(jsonPath("$[*].username", contains("boss")));
		as(SONNE, sonne, get("/admin/categories")).andExpect(status().isOk()).andExpect(jsonPath("$", empty()));
		as(SONNE, sonne, get("/menu")).andExpect(status().isOk()).andExpect(jsonPath("$.categories", empty()));
		as(SONNE, sonne, get("/admin/tables")).andExpect(status().isOk()).andExpect(jsonPath("$", empty()));
		as(SONNE, sonne, get("/orders")).andExpect(status().isOk()).andExpect(jsonPath("$", empty()));
		as(BAEREN, baeren, get("/orders")).andExpect(jsonPath("$[*].tableLabel", contains("7")));
	}

	/** Scenario "Login does not cross businesses". */
	@Test
	void waiterOfOneBusinessCannotLogInAtAnother() throws Exception {
		createStaff(SONNE, "mia", Role.WAITER, "2222");

		mvc.perform(post("/auth/login").with(at(BAEREN))
			.contentType(MediaType.APPLICATION_JSON)
			.content(json("username", "mia", "pin", "2222"))).andExpect(status().isUnauthorized());
		login(SONNE, "mia", "2222");
	}

	/** Scenario "Session does not cross businesses". */
	@Test
	void sessionOfOneBusinessIsRejectedAtAnother() throws Exception {
		String sonne = waiterToken(SONNE);
		waiterToken(BAEREN); // same username and PIN at baeren, other session

		as(BAEREN, sonne, get("/menu")).andExpect(status().isUnauthorized());
		as(SONNE, sonne, get("/menu")).andExpect(status().isOk());
	}

	/** Scenario "Login limit stays with its business". */
	@Test
	void loginLimitStaysWithItsBusiness() throws Exception {
		createStaff(SONNE, "anna", Role.WAITER, "4711");
		createStaff(BAEREN, "anna", Role.WAITER, "4711");
		for (int i = 0; i < 20; i++) {
			mvc.perform(post("/auth/login").with(at(SONNE))
				.contentType(MediaType.APPLICATION_JSON)
				.content(json("username", "user" + i, "pin", "0000"))).andExpect(status().isUnauthorized());
		}
		mvc.perform(post("/auth/login").with(at(SONNE))
			.contentType(MediaType.APPLICATION_JSON)
			.content(json("username", "anna", "pin", "4711"))).andExpect(status().isUnauthorized());

		login(BAEREN, "anna", "4711");
	}

	/** Scenario "Images stay with their business" (task 3.1). */
	@Test
	void imagesStayWithTheirBusiness() throws Exception {
		String baeren = adminToken(BAEREN);
		String sonne = adminToken(SONNE);
		String baerenRef = upload(BAEREN, baeren, item(BAEREN, "Food", "Rösti", 2200), TestImages.png(40, 30));
		String sonneRef = upload(SONNE, sonne, item(SONNE, "Food", "Pizza", 1900), TestImages.png(30, 40));

		mvc.perform(get("/images/" + baerenRef).with(at(BAEREN))).andExpect(status().isOk());
		mvc.perform(get("/images/" + sonneRef).with(at(SONNE))).andExpect(status().isOk());
		mvc.perform(get("/images/" + sonneRef).with(at(BAEREN))).andExpect(status().isNotFound());
		mvc.perform(get("/images/" + baerenRef).with(at(SONNE))).andExpect(status().isNotFound());
		assertThat(IMAGES.resolve(BAEREN).resolve(baerenRef)).exists();
		assertThat(IMAGES.resolve(SONNE).resolve(sonneRef)).exists();
		assertThat(Files.exists(IMAGES.resolve(baerenRef))).isFalse();
	}

	private String upload(String code, String token, long itemId, byte[] png) throws Exception {
		String url = JsonPath.read(mvc.perform(multipart("/admin/items/" + itemId + "/image")
			.file(new MockMultipartFile("file", "photo.png", "image/png", png))
			.with(at(code))
			.with(bearer(token))).andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString(), "$.imageUrl");
		return url.substring(url.lastIndexOf('/') + 1);
	}

	/** Settings of one business have no effect on another; the feature cache is per business (task 3.2). */
	@Test
	void featureSwitchedOnInOneBusinessOnly() throws Exception {
		assertThat(in(BAEREN, () -> settingsService.enabled(Feature.CUSTOMERS))).isFalse();
		assertThat(in(SONNE, () -> settingsService.enabled(Feature.CUSTOMERS))).isFalse();

		inBusiness(BAEREN, () -> settingsService.updateFeatures(EnumSet.of(Feature.TABLES, Feature.CUSTOMERS)));

		assertThat(in(BAEREN, () -> settingsService.enabled(Feature.CUSTOMERS))).isTrue();
		assertThat(in(SONNE, () -> settingsService.enabled(Feature.CUSTOMERS))).isFalse();
		String sonne = waiterToken(SONNE);
		as(SONNE, sonne, get("/settings")).andExpect(jsonPath("$.features.customers").value(false));
		as(SONNE, sonne, get("/customers")).andExpect(status().isConflict());
	}

	/** {@code GET /installation} and the QR code card use the code of the requesting business (task 3.3). */
	@Test
	void installationAndQrCardShowTheRequestingBusiness() throws Exception {
		mvc.perform(get("/installation").with(at(BAEREN))).andExpect(jsonPath("$.businessName").value(BAEREN));
		mvc.perform(get("/installation").with(at(SONNE))).andExpect(jsonPath("$.businessName").value(SONNE));

		inBusiness(SONNE, () -> jdbc.sql("""
				UPDATE installation_settings SET feature_self_ordering = TRUE, feature_tables = FALSE,
				    feature_stations = FALSE, guest_token = 'biz-sonne'""").update());
		settingsService.clearCache();
		byte[] pdf = as(SONNE, adminToken(SONNE), get("/admin/self-ordering/qr-code.pdf"))
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsByteArray();

		String text = new PdfTextExtractor(new PdfReader(pdf)).getTextFromPage(1);
		assertThat(text).contains(SONNE).doesNotContain(BAEREN);
	}

	// --- Requirement: Failure of one business's database is contained

	/** Scenarios "One database unreachable" and "Database back". */
	@Test
	void unreachableDatabaseIsContainedAndComesBack() throws Exception {
		String baeren = waiterToken(BAEREN);
		long beer = item(BAEREN, "Bier", "Lager", 600);
		acceptConnections(SONNE, false);
		try {
			mvc.perform(get("/installation").with(at(SONNE))).andExpect(status().isServiceUnavailable());
			postJson(BAEREN, baeren, "/orders", order("1", beer)).andExpect(status().isCreated());
			mvc.perform(get("/health").with(at(SONNE))).andExpect(status().isServiceUnavailable());
			postJson(BAEREN, baeren, "/orders", order("2", beer)).andExpect(status().isCreated());
		}
		finally {
			acceptConnections(SONNE, true);
		}
		org.awaitility.Awaitility.await()
			.atMost(java.time.Duration.ofSeconds(30))
			.pollInterval(java.time.Duration.ofMillis(500))
			.untilAsserted(() -> mvc.perform(get("/installation").with(at(SONNE))).andExpect(status().isOk()));
		assertThat(count(BAEREN, "orders")).isEqualTo(2);
	}

	/** Requests to baeren keep working while sonne's database is stopped mid-way (no request waits on sonne). */
	@Test
	void ordersOfOneBusinessGoOnWhileAnotherIsDown() throws Exception {
		String baeren = waiterToken(BAEREN);
		long beer = item(BAEREN, "Bier", "Lager", 600);
		AtomicBoolean running = new AtomicBoolean(true);
		AtomicInteger failures = new AtomicInteger();
		Thread sonneLoad = Thread.ofVirtual().start(() -> {
			while (running.get()) {
				try {
					mvc.perform(get("/installation").with(at(SONNE)));
				}
				catch (Exception ex) {
					failures.incrementAndGet();
				}
			}
		});
		acceptConnections(SONNE, false);
		try {
			for (int i = 0; i < 20; i++) {
				postJson(BAEREN, baeren, "/orders", order(String.valueOf(i), beer)).andExpect(status().isCreated());
			}
		}
		finally {
			running.set(false);
			sonneLoad.join();
			acceptConnections(SONNE, true);
		}
		assertThat(failures).hasValue(0);
		assertThat(count(BAEREN, "orders")).isEqualTo(20);
	}

	// --- one call per controller area: only the requesting business is read or changed

	@Test
	void menuCallChangesOnlyItsBusiness() throws Exception {
		postJson(BAEREN, adminToken(BAEREN), "/admin/categories", json("name", "Bier")).andExpect(status().isCreated());
		assertThat(count(BAEREN, "category")).isOne();
		assertThat(count(SONNE, "category")).isZero();
	}

	@Test
	void orderCallChangesOnlyItsBusiness() throws Exception {
		long beer = item(BAEREN, "Bier", "Lager", 600);
		postJson(SONNE, waiterToken(SONNE), "/orders", order("1", item(SONNE, "Bier", "Lager", 600)))
			.andExpect(status().isCreated());

		postJson(BAEREN, waiterToken(BAEREN), "/orders", order("1", beer)).andExpect(status().isCreated());

		assertThat(count(BAEREN, "orders")).isEqualTo(1);
		assertThat(count(SONNE, "orders")).isEqualTo(1);
	}

	@Test
	void tableCallChangesOnlyItsBusiness() throws Exception {
		postJson(BAEREN, adminToken(BAEREN), "/admin/tables", json("number", "5")).andExpect(status().isCreated());
		assertThat(count(BAEREN, "dining_table")).isOne();
		assertThat(count(SONNE, "dining_table")).isZero();
	}

	@Test
	void staffCallChangesOnlyItsBusiness() throws Exception {
		postJson(BAEREN, adminToken(BAEREN), "/admin/staff",
				json("username", "kurt", "displayName", "Kurt", "role", "waiter", "pin", "1234"))
			.andExpect(status().isCreated());
		assertThat(in(BAEREN, () -> staffRepository.findByUsername("kurt"))).isPresent();
		assertThat(in(SONNE, () -> staffRepository.findByUsername("kurt"))).isEmpty();
	}

	@Test
	void invoiceAndReportCallsReadOnlyTheirBusiness() throws Exception {
		for (String code : new String[] { BAEREN, SONNE }) {
			inBusiness(code, () -> {
				settingsService.applyTemplate(Template.SALON);
				settingsService.updateDetails(new SettingsService.DetailsInput("Salon " + code, "Gasse 1", "3000",
						"Bern", null, null, null, null, null, false, null, null, null));
			});
		}
		String baeren = waiterToken(BAEREN);
		String sonne = adminToken(SONNE);
		long facial = item(BAEREN, "Face", "Facial", 12000);
		long customer = id(postJson(BAEREN, baeren, "/customers",
				json("firstName", "Laura", "lastName", "Meier", "street", "Gasse 2", "postalCode", "3000", "city", "Bern"))
			.andExpect(status().isCreated()));
		long order = id(postJson(BAEREN, baeren, "/orders",
				"{\"customerId\":" + customer + ",\"lines\":[{\"menuItemId\":" + facial + ",\"qty\":1}]}")
			.andExpect(status().isCreated()));
		long invoice = id(as(BAEREN, baeren, post("/orders/" + order + "/invoice")).andExpect(status().isCreated()));

		as(BAEREN, baeren, get("/invoices")).andExpect(jsonPath("$[*].id", contains((int) invoice)));
		as(SONNE, sonne, get("/invoices")).andExpect(jsonPath("$", empty()));
		as(SONNE, sonne, get("/invoices/" + invoice)).andExpect(status().isNotFound());
		String period = "?from=" + LocalDate.now().minusDays(1) + "&to=" + LocalDate.now().plusDays(1);
		as(SONNE, sonne, get("/admin/reports/sales" + period)).andExpect(status().isOk())
			.andExpect(jsonPath("$.summary.invoiceCount").value(0));
		as(BAEREN, adminToken(BAEREN), get("/admin/reports/sales" + period))
			.andExpect(jsonPath("$.summary.invoiceCount").value(1));
	}

	@Test
	void guestCallReadsOnlyItsBusiness() throws Exception {
		selfOrdering(BAEREN);
		selfOrdering(SONNE);

		mvc.perform(get("/guest/entry/biz-baeren").with(at(BAEREN))).andExpect(jsonPath("$.state").value("ok"));
		mvc.perform(get("/guest/entry/biz-baeren").with(at(SONNE)))
			.andExpect(jsonPath("$.state").value("invalid_code"));
	}

	/** Counter self-ordering with Payrexx, business QR token {@code biz-<code>}. */
	private void selfOrdering(String code) {
		inBusiness(code, () -> jdbc.sql("""
				UPDATE installation_settings SET feature_self_ordering = TRUE, feature_tables = FALSE,
				    feature_stations = FALSE, guest_token = ?, payment_provider = 'payrexx',
				    payment_instance = ?, payment_secret = ?""")
			.params("biz-" + code, code, FakePaymentProvider.GOOD_SECRET)
			.update());
		settingsService.clearCache();
	}

	/** A payment notification sent to one business never confirms an order of another. */
	@Test
	void paymentWebhookChangesOnlyItsBusiness() throws Exception {
		selfOrdering(BAEREN);
		selfOrdering(SONNE);
		long beer = item(SONNE, "Drinks", "Beer", 600);
		String submitted = mvc
			.perform(post("/guest/orders").with(at(SONNE))
				.contentType(MediaType.APPLICATION_JSON)
				.content("{\"entry\":\"biz-sonne\",\"guestName\":\"Mia\",\"lines\":[{\"menuItemId\":" + beer
						+ ",\"qty\":1}]}"))
			.andExpect(status().isCreated())
			.andReturn()
			.getResponse()
			.getContentAsString();
		String key = JsonPath.read(submitted, "$.guestKey");
		payments.capture(payments.lastRef());
		String notification = """
				{"transaction":{"id":77,"status":"confirmed","invoice":{"paymentRequestId":%s}}}"""
			.formatted(payments.lastRef());

		mvc.perform(post("/payments/webhook/payrexx").with(at(BAEREN))
			.contentType(MediaType.APPLICATION_JSON)
			.content(notification)).andExpect(status().isOk());
		assertThat(orderStatus(SONNE, key)).isEqualTo("pending_payment");

		mvc.perform(post("/payments/webhook/payrexx").with(at(SONNE))
			.contentType(MediaType.APPLICATION_JSON)
			.content(notification)).andExpect(status().isOk());
		assertThat(orderStatus(SONNE, key)).isEqualTo("sent");
	}

	private String orderStatus(String code, String guestKey) {
		return in(code, () -> jdbc.sql("SELECT status FROM orders WHERE guest_key = ?")
			.param(guestKey)
			.query(String.class)
			.single());
	}

}
