package ch.paynesh.pos.payment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.contains;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

import ch.paynesh.pos.support.IntegrationTest;

/** Spec online-payment, "Payment provider settings" and "Provider is replaceable" (change self-ordering, task 3.2). */
class PaymentSettingsTest extends IntegrationTest {

	/** Scenario "Save credentials". */
	@Test
	void savedSecretIsNeverReturned() throws Exception {
		String admin = adminToken();

		String body = save(admin, json("provider", "payrexx", "instance", "baeren", "secret", "good"))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.provider").value("payrexx"))
			.andExpect(jsonPath("$.instance").value("baeren"))
			.andExpect(jsonPath("$.secretSaved").value(true))
			.andExpect(jsonPath("$.secret").doesNotExist())
			.andReturn()
			.getResponse()
			.getContentAsString();
		assertThat(body).doesNotContain("good");

		String read = mvc.perform(get("/admin/payment-provider").header(HttpHeaders.AUTHORIZATION, bearer(admin)))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.instance").value("baeren"))
			.andExpect(jsonPath("$.secretSaved").value(true))
			.andReturn()
			.getResponse()
			.getContentAsString();
		assertThat(read).doesNotContain("good");
		assertThat(mvc.perform(get("/settings").header(HttpHeaders.AUTHORIZATION, bearer(admin)))
			.andReturn()
			.getResponse()
			.getContentAsString()).doesNotContain("good").doesNotContain("baeren");
	}

	@Test
	void blankSecretKeepsTheSavedOneButTheFirstSaveNeedsIt() throws Exception {
		String admin = adminToken();
		save(admin, json("provider", "payrexx", "instance", "baeren", "secret", "")).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.errors.secret").value("Enter the API secret"));

		save(admin, json("provider", "payrexx", "instance", "baeren", "secret", "good")).andExpect(status().isOk());
		save(admin, json("provider", "payrexx", "instance", "sonne", "secret", null)).andExpect(status().isOk())
			.andExpect(jsonPath("$.instance").value("sonne"))
			.andExpect(jsonPath("$.secretSaved").value(true));

		assertThat(jdbc.sql("SELECT payment_secret FROM installation_settings").query(String.class).single())
			.isEqualTo("good");
	}

	/** Scenario "Test credentials". */
	@Test
	void testReportsRejectedCredentials() throws Exception {
		String admin = adminToken();
		save(admin, json("provider", "payrexx", "instance", "baeren", "secret", "wrong")).andExpect(status().isOk());

		test(admin).andExpect(status().isConflict())
			.andExpect(jsonPath("$.detail").value("The payment provider rejected the credentials"));

		save(admin, json("provider", "payrexx", "instance", "baeren", "secret", "good")).andExpect(status().isOk());
		test(admin).andExpect(status().isOk()).andExpect(jsonPath("$.ok").value(true));

		payments.unavailable = true;
		test(admin).andExpect(status().isBadGateway());
	}

	@Test
	void testWithoutCredentialsSaysSo() throws Exception {
		test(adminToken()).andExpect(status().isConflict())
			.andExpect(jsonPath("$.detail").value("No payment provider credentials are saved"));
	}

	/** Scenario "Waiter cannot read credentials". */
	@Test
	void waiterCannotReadOrChangeCredentials() throws Exception {
		String waiter = waiterToken();
		mvc.perform(get("/admin/payment-provider").header(HttpHeaders.AUTHORIZATION, bearer(waiter)))
			.andExpect(status().isForbidden());
		save(waiter, json("provider", "payrexx", "instance", "baeren", "secret", "good"))
			.andExpect(status().isForbidden());
		test(waiter).andExpect(status().isForbidden());
	}

	/** Scenario "Only Payrexx selectable". */
	@Test
	void onlyPayrexxIsSelectable() throws Exception {
		String admin = adminToken();
		mvc.perform(get("/admin/payment-provider").header(HttpHeaders.AUTHORIZATION, bearer(admin)))
			.andExpect(jsonPath("$.providers", contains("payrexx")))
			.andExpect(jsonPath("$.secretSaved").value(false));

		save(admin, json("provider", "stripe", "instance", "baeren", "secret", "good"))
			.andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.errors.provider").exists());
	}

	private ResultActions save(String token, String body) throws Exception {
		return mvc.perform(put("/admin/payment-provider").header(HttpHeaders.AUTHORIZATION, bearer(token))
			.contentType(MediaType.APPLICATION_JSON)
			.content(body));
	}

	private ResultActions test(String token) throws Exception {
		return mvc.perform(post("/admin/payment-provider/test").header(HttpHeaders.AUTHORIZATION, bearer(token)));
	}

}
