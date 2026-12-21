package ch.paynesh.pos.settings;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;

import ch.paynesh.pos.support.IntegrationTest;

/**
 * Spec business-features, "Self-ordering only on hosted installations" and "Self-ordering off after the update" on an
 * on-site installation (change self-ordering, design D11). See {@link SelfOrderingHostedSettingsTest}.
 */
class SelfOrderingSettingsTest extends IntegrationTest {

	static final String COUNTER_WITH_SELF_ORDERING = """
			{"tables":false,"stations":false,"customers":false,"invoices":false,"sales-report":false,"inventory":false,"self-ordering":true}""";

	/** Scenarios "On-site installation" and "Self-ordering off after the update". */
	@Test
	void onSiteSelfOrderingIsOffAndCannotBeSwitchedOn() throws Exception {
		String admin = adminToken();
		mvc.perform(get("/settings").header(HttpHeaders.AUTHORIZATION, bearer(admin)))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.features['self-ordering']").value(false))
			.andExpect(jsonPath("$.selfOrderingAvailable").value(false));

		features(admin, COUNTER_WITH_SELF_ORDERING).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.errors['self-ordering']")
				.value("Self-ordering is only available on hosted installations"));

		mvc.perform(get("/settings").header(HttpHeaders.AUTHORIZATION, bearer(admin)))
			.andExpect(jsonPath("$.features['self-ordering']").value(false))
			.andExpect(jsonPath("$.features.tables").value(true));
	}

	private ResultActions features(String token, String body) throws Exception {
		return mvc.perform(put("/admin/settings/features").header(HttpHeaders.AUTHORIZATION, bearer(token))
			.contentType(MediaType.APPLICATION_JSON)
			.content(body));
	}

}
