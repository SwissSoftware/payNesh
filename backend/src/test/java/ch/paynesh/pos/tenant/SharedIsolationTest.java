package ch.paynesh.pos.tenant;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.test.web.servlet.request.AbstractMockHttpServletRequestBuilder;
import org.springframework.test.web.servlet.request.RequestPostProcessor;

import com.jayway.jsonpath.JsonPath;

import ch.paynesh.pos.staff.Role;
import ch.paynesh.pos.support.SharedTenancyTest;
import ch.paynesh.pos.support.TestImages;

/**
 * Spec hosted-installations with two businesses in one shared backend whose data collides on ids, usernames, file
 * names, and printer names (change shared-backend-for-hosted-businesses, tasks 3.1 and 3.2). Each database starts from
 * the same empty state, so the first staff member, category, and printer of both get the same ids.
 */
class SharedIsolationTest extends SharedTenancyTest {

	private static <B extends AbstractMockHttpServletRequestBuilder<B>> B auth(B request, String token) {
		return request.header(HttpHeaders.AUTHORIZATION, bearer(token));
	}

	// --- One isolated installation per business

	/** Scenario "Data stays with its business". */
	@Test
	void adminSeesOnlyTheDataOfTheirBusiness() throws Exception {
		String baerenAdmin = admin(BAEREN);
		String sonneAdmin = admin(SONNE);
		long baerenAnna = createStaff(BAEREN, "anna", Role.WAITER, "1111");
		long sonneAnna = createStaff(SONNE, "anna", Role.WAITER, "2222");
		in(BAEREN, () -> menu.insertCategory("Bären-Karte"));
		in(SONNE, () -> menu.insertCategory("Sonnen-Karte"));
		assertThat(baerenAnna).as("ids collide").isEqualTo(sonneAnna);

		String staff = mvc.perform(auth(as(BAEREN, get("/admin/staff")), baerenAdmin))
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString();
		assertThat(JsonPath.<List<String>>read(staff, "$[*].displayName")).containsExactlyInAnyOrder("boss Display",
				"anna Display");
		mvc.perform(auth(as(BAEREN, get("/admin/categories")), baerenAdmin))
			.andExpect(jsonPath("$[*].name").value(org.hamcrest.Matchers.contains("Bären-Karte")));
		mvc.perform(auth(as(SONNE, get("/admin/categories")), sonneAdmin))
			.andExpect(jsonPath("$[*].name").value(org.hamcrest.Matchers.contains("Sonnen-Karte")));
	}

	/** Scenario "Login does not cross businesses". */
	@Test
	void waiterOfOneBusinessCannotLogInAtAnother() throws Exception {
		createStaff(BAEREN, "anna", Role.WAITER, "1111");
		createStaff(SONNE, "anna", Role.WAITER, "2222");
		createStaff(SONNE, "fritz", Role.WAITER, "3333");

		for (String[] attempt : List.of(new String[] { "anna", "2222" }, new String[] { "fritz", "3333" })) {
			mvc.perform(as(BAEREN, post("/auth/login")).contentType(MediaType.APPLICATION_JSON)
				.content("{\"username\":\"%s\",\"pin\":\"%s\"}".formatted(attempt[0], attempt[1])))
				.andExpect(status().isUnauthorized())
				.andExpect(jsonPath("$.detail").value("Invalid credentials"));
		}
		login(BAEREN, "anna", "1111");
	}

	/** Scenario "Session of one business not valid at another". */
	@Test
	void sessionTokenOfOneBusinessIsRejectedAtAnother() throws Exception {
		createStaff(BAEREN, "anna", Role.WAITER, "1111");
		String sonneToken = waiter(SONNE);

		mvc.perform(auth(as(BAEREN, get("/auth/me")), sonneToken)).andExpect(status().isUnauthorized());
		mvc.perform(auth(as(SONNE, get("/auth/me")), sonneToken)).andExpect(status().isOk());
	}

	/** Scenario "Data stays with its business in a shared backend": printers with the same name and id. */
	@Test
	void printersWithTheSameNameAndIdStayWithTheirBusiness() throws Exception {
		String baerenAdmin = admin(BAEREN);
		String sonneAdmin = admin(SONNE);
		long[] baerenPizza = item(BAEREN, "Pizza", "Margherita");
		long[] sonnePizza = item(SONNE, "Pasta", "Carbonara");
		long baerenPrinter = (long) usbPrinter(BAEREN, baerenAdmin, "Theke", baerenPizza[0])[0];
		long sonnePrinter = (long) usbPrinter(SONNE, sonneAdmin, "Theke", sonnePizza[0])[0];
		assertThat(baerenPrinter).as("ids collide").isEqualTo(sonnePrinter);

		mvc.perform(auth(as(BAEREN, get("/admin/printers")), baerenAdmin))
			.andExpect(jsonPath("$.printers.length()").value(1))
			.andExpect(jsonPath("$.printers[0].categories[0].name").value("Pizza"));
		mvc.perform(auth(as(SONNE, get("/admin/printers")), sonneAdmin))
			.andExpect(jsonPath("$.printers.length()").value(1))
			.andExpect(jsonPath("$.printers[0].categories[0].name").value("Pasta"));
		in(BAEREN, () -> menu.insertCategory("Extra"));
		mvc.perform(auth(as(SONNE, get("/admin/categories")), sonneAdmin))
			.andExpect(jsonPath("$[*].name").value(org.hamcrest.Matchers.contains("Pasta")));
	}

	/** Scenario "Data stays with its business in a shared backend": menu image with the same file name. */
	@Test
	void menuImageOfOneBusinessIsNotServedForAnother() throws Exception {
		String baerenAdmin = admin(BAEREN);
		long[] pizza = item(BAEREN, "Pizza", "Margherita");
		String body = mvc
			.perform(auth(as(BAEREN, multipart("/admin/items/" + pizza[1] + "/image")
				.file(new MockMultipartFile("file", "p.png", "image/png", TestImages.png(64, 64)))), baerenAdmin))
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString();
		String ref = JsonPath.read(body, "$.imageUrl");
		ref = ref.substring(ref.lastIndexOf('/') + 1);

		mvc.perform(as(BAEREN, get("/images/" + ref))).andExpect(status().isOk());
		mvc.perform(as(SONNE, get("/images/" + ref))).andExpect(status().isNotFound());
	}

	/** Scenario "Data stays with its business in a shared backend": the logo. */
	@Test
	void logoOfOneBusinessIsNotServedForAnother() throws Exception {
		String baerenAdmin = admin(BAEREN);
		String sonneAdmin = admin(SONNE);
		String body = mvc
			.perform(auth(as(BAEREN, multipart("/admin/settings/logo")
				.file(new MockMultipartFile("file", "logo.png", "image/png", TestImages.png(120, 60)))), baerenAdmin))
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString();
		String logoUrl = JsonPath.read(body, "$.logoUrl");
		String ref = logoUrl.substring(logoUrl.lastIndexOf('/') + 1);

		mvc.perform(as(BAEREN, get("/logos/" + ref))).andExpect(status().isOk());
		mvc.perform(as(SONNE, get("/logos/" + ref))).andExpect(status().isNotFound());
		mvc.perform(auth(as(SONNE, get("/settings")), sonneAdmin)).andExpect(jsonPath("$.logoUrl").doesNotExist());
	}

	/** A print bridge paired with one business reaches nothing of another. */
	@Test
	void bridgeTokenOfOneBusinessIsRejectedAtAnother() throws Exception {
		admin(BAEREN);
		long[] baerenPizza = item(BAEREN, "Pizza", "Margherita");
		String baerenAdmin = login(BAEREN, "boss", "1111");
		usbPrinter(BAEREN, baerenAdmin, "Theke", baerenPizza[0]);
		String sonneAdmin = admin(SONNE);
		long[] sonnePizza = item(SONNE, "Pizza", "Margherita");
		String sonneToken = (String) usbPrinter(SONNE, sonneAdmin, "Theke", sonnePizza[0])[1];

		mvc.perform(as(BAEREN, post("/bridge/poll")).header(HttpHeaders.AUTHORIZATION, "Bridge " + sonneToken)
			.contentType(MediaType.APPLICATION_JSON)
			.content("{\"status\":\"ready\"}")).andExpect(status().isUnauthorized());
		mvc.perform(as(SONNE, post("/bridge/poll")).header(HttpHeaders.AUTHORIZATION, "Bridge " + sonneToken)
			.contentType(MediaType.APPLICATION_JSON)
			.content("{\"status\":\"ready\"}")).andExpect(status().isOk());
	}

	/** Cached features of one business do not leak into another (design D6). */
	@Test
	void featureSwitchesArePerBusiness() throws Exception {
		String baerenAdmin = admin(BAEREN);
		String sonneAdmin = admin(SONNE);
		mvc.perform(auth(as(BAEREN, org.springframework.test.web.servlet.request.MockMvcRequestBuilders
			.put("/admin/settings/features")), baerenAdmin).contentType(MediaType.APPLICATION_JSON)
			.content("{\"tables\":true,\"stations\":true,\"customers\":true,\"invoices\":false,\"sales-report\":false}")).andExpect(status().isOk());

		mvc.perform(auth(as(BAEREN, get("/settings")), baerenAdmin))
			.andExpect(jsonPath("$.features.customers").value(true));
		mvc.perform(auth(as(SONNE, get("/settings")), sonneAdmin))
			.andExpect(jsonPath("$.features.customers").value(false));
	}

	// --- Login limits per business (3.2)

	private static RequestPostProcessor from(String address) {
		return request -> {
			request.setRemoteAddr(address);
			request.setAttribute(TenantFilter.FORWARDED_ATTRIBUTE, Boolean.TRUE);
			return request;
		};
	}

	/** Scenario "Blocked address at one business only". */
	@Test
	void addressBlockedAtOneBusinessCanStillLogInAtAnother() throws Exception {
		createStaff(BAEREN, "anna", Role.WAITER, "1111");
		createStaff(SONNE, "anna", Role.WAITER, "2222");
		String address = "203.0.113.50";
		for (int i = 0; i < 20; i++) {
			mvc.perform(as(BAEREN, post("/auth/login")).with(from(address))
				.contentType(MediaType.APPLICATION_JSON)
				.content("{\"username\":\"user%d\",\"pin\":\"0000\"}".formatted(i))).andExpect(status().isUnauthorized());
		}

		mvc.perform(as(BAEREN, post("/auth/login")).with(from(address))
			.contentType(MediaType.APPLICATION_JSON)
			.content("{\"username\":\"anna\",\"pin\":\"1111\"}")).andExpect(status().isUnauthorized());
		mvc.perform(as(SONNE, post("/auth/login")).with(from(address))
			.contentType(MediaType.APPLICATION_JSON)
			.content("{\"username\":\"anna\",\"pin\":\"2222\"}")).andExpect(status().isOk());
	}

	// --- Business identified by its subdomain only (3.2)

	/** Scenario "Forged business header ignored": only Caddy's header counts, nothing else the client sends. */
	@Test
	void businessIsNotTakenFromQueryParametersOrTheBody() throws Exception {
		in(BAEREN, () -> jdbc.sql("UPDATE installation_settings SET business_name = 'Bären'").update());
		in(SONNE, () -> jdbc.sql("UPDATE installation_settings SET business_name = 'Sonne'").update());

		mvc.perform(as(BAEREN, get("/installation")).param("business", SONNE).param(TenantFilter.HEADER, SONNE))
			.andExpect(jsonPath("$.businessName").value("Bären"));
		createStaff(BAEREN, "anna", Role.WAITER, "1111");
		createStaff(SONNE, "anna", Role.WAITER, "2222");
		mvc.perform(as(BAEREN, post("/auth/login")).contentType(MediaType.APPLICATION_JSON)
			.content("{\"username\":\"anna\",\"pin\":\"2222\",\"business\":\"sonne\"}"))
			.andExpect(status().isUnauthorized());
	}

	/** A client that reaches the backend directly cannot pick a business with the header. */
	@Test
	void forgedHeaderFromOutsideTheProxySelectsNoBusiness() throws Exception {
		mvc.perform(get("/installation").header(TenantFilter.HEADER, SONNE).with(request -> {
			request.setRemoteAddr("198.51.100.7");
			return request;
		})).andExpect(status().isNotFound());
	}

}
