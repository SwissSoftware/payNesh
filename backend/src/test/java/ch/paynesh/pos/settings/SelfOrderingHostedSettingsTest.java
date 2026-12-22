package ch.paynesh.pos.settings;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.ResultActions;

import ch.paynesh.pos.support.IntegrationTest;

/**
 * Spec business-features, "Self-ordering only on hosted installations" and "Template keeps self-ordering" on a hosted
 * installation (change self-ordering, design D11).
 */
@TestPropertySource(properties = "pos.hosted=true")
class SelfOrderingHostedSettingsTest extends IntegrationTest {

	/** Scenario "Hosted café without tables". */
	@Test
	void hostedCafeWithoutTablesSwitchesSelfOrderingOn() throws Exception {
		String admin = adminToken();
		mvc.perform(get("/settings").header(HttpHeaders.AUTHORIZATION, bearer(admin)))
			.andExpect(jsonPath("$.selfOrderingAvailable").value(true));

		features(admin, SelfOrderingSettingsTest.COUNTER_WITH_SELF_ORDERING).andExpect(status().isOk())
			.andExpect(jsonPath("$.features['self-ordering']").value(true))
			.andExpect(jsonPath("$.features.tables").value(false));
	}

	/** Scenario "Template keeps self-ordering". */
	@Test
	void templateKeepsSelfOrdering() throws Exception {
		String admin = adminToken();
		features(admin, SelfOrderingSettingsTest.COUNTER_WITH_SELF_ORDERING).andExpect(status().isOk());

		template(admin, "counter").andExpect(status().isOk())
			.andExpect(jsonPath("$.features['self-ordering']").value(true))
			.andExpect(jsonPath("$.features.tables").value(false));
		template(admin, "restaurant").andExpect(status().isOk())
			.andExpect(jsonPath("$.features['self-ordering']").value(true))
			.andExpect(jsonPath("$.features.tables").value(true));
	}

	private ResultActions features(String token, String body) throws Exception {
		return mvc.perform(put("/admin/settings/features").header(HttpHeaders.AUTHORIZATION, bearer(token))
			.contentType(MediaType.APPLICATION_JSON)
			.content(body));
	}

	private ResultActions template(String token, String template) throws Exception {
		return mvc.perform(post("/admin/settings/template").header(HttpHeaders.AUTHORIZATION, bearer(token))
			.contentType(MediaType.APPLICATION_JSON)
			.content(json("template", template)));
	}

}
