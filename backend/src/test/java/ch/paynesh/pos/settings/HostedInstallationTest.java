package ch.paynesh.pos.settings;

import static org.hamcrest.Matchers.aMapWithSize;
import static org.hamcrest.Matchers.anyOf;
import static org.hamcrest.Matchers.is;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.context.TestPropertySource;

import ch.paynesh.pos.support.IntegrationTest;
import ch.paynesh.pos.tenant.Tenants;

/**
 * Spec hosted-installations, "Business name for the app" (with the business language, change
 * add-multilanguage-support) and "API description not public on hosted installations",
 * with the settings a hosted backend runs with.
 */
@TestPropertySource(properties = { "pos.business-code=baeren", "springdoc.api-docs.enabled=false" })
class HostedInstallationTest extends IntegrationTest {

	@Autowired
	private Tenants tenants;

	@Test
	void theBusinessNameAndLanguageAreAvailableWithoutLoginAndNothingElse() throws Exception {
		jdbc.sql("""
				UPDATE installation_settings SET business_name = 'Restaurant Bären', street = 'Gasse 1',
				    language = 'de'""").update();
		settingsService.clearCache();

		mvc.perform(get("/installation"))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$", aMapWithSize(2)))
			.andExpect(jsonPath("$.businessName").value("Restaurant Bären"))
			.andExpect(jsonPath("$.language").value("de"));
	}

	@Test
	void withoutABusinessNameTheCodeIsShown() throws Exception {
		// "baeren" from the settings; in shared mode the business the request is for.
		mvc.perform(get("/installation"))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.businessName").value(tenants.current().code()));
	}

	@Test
	void theApiDescriptionIsNotServedWithoutSession() throws Exception {
		mvc.perform(get("/v3/api-docs"))
			.andExpect(result -> org.hamcrest.MatcherAssert.assertThat(result.getResponse().getStatus(),
					anyOf(is(401), is(404))));
	}

}
