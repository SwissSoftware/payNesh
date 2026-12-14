package ch.paynesh.pos.settings;

import static org.assertj.core.api.Assertions.assertThat;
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

/**
 * The business language setting (spec localization, "Business language" and "Server messages in the business
 * language") and the terms that follow it (spec business-features, "Configurable terms"; change
 * add-multilanguage-support, design D1, D3, D5).
 */
class LanguageSettingsTest extends IntegrationTest {

	@Test
	void adminSwitchesToFrenchAndEveryUserSeesIt() throws Exception {
		String admin = adminToken();
		String waiter = waiterToken();

		save(admin, "{\"businessName\":\"Bistro\",\"vatEnabled\":false,\"language\":\"fr\"}")
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.language").value("fr"));

		assertThat(settingsService.language()).isEqualTo(Language.FR);
		mvc.perform(get("/settings").header(HttpHeaders.AUTHORIZATION, bearer(waiter)))
			.andExpect(jsonPath("$.language").value("fr"));
		mvc.perform(get("/installation")).andExpect(jsonPath("$.language").value("fr"));
	}

	@Test
	void missingLanguageKeepsTheCurrentOne() throws Exception {
		setLanguage(Language.IT);
		save(adminToken(), "{\"businessName\":\"Bistro\",\"vatEnabled\":false}")
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.language").value("it"));
	}

	@Test
	void waiterCannotChangeTheLanguage() throws Exception {
		save(waiterToken(), "{\"businessName\":\"Bistro\",\"vatEnabled\":false,\"language\":\"fr\"}")
			.andExpect(status().isForbidden());
		assertThat(settingsService.language()).isEqualTo(Language.EN);
	}

	@Test
	void unsupportedLanguageIsRejected() throws Exception {
		save(adminToken(), "{\"businessName\":\"Bistro\",\"vatEnabled\":false,\"language\":\"pt\"}")
			.andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.errors.language").value("Choose English, German, French, Italian, or Spanish"));
		assertThat(settingsService.language()).isEqualTo(Language.EN);
	}

	@Test
	void templateIsAppliedInTheBusinessLanguage() throws Exception {
		setLanguage(Language.DE);
		template(adminToken(), "salon").andExpect(status().isOk())
			.andExpect(jsonPath("$.terms.waiter").value("Mitarbeiter"))
			.andExpect(jsonPath("$.terms.items").value("Leistungen"))
			.andExpect(jsonPath("$.terms.send").value("Bestätigen"));
	}

	/** Spec business-features, "Default terms follow a language change". */
	@Test
	void defaultTermsFollowALanguageChange() throws Exception {
		String admin = adminToken();
		setLanguage(Language.DE);
		template(admin, "restaurant").andExpect(jsonPath("$.terms.waiter").value("Kellner"));

		save(admin, "{\"businessName\":\"Bistro\",\"vatEnabled\":false,\"street\":\"Rue 1\",\"postalCode\":\"1000\","
				+ "\"city\":\"Lausanne\",\"language\":\"fr\"}")
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.terms.waiter").value("Serveur"))
			.andExpect(jsonPath("$.terms.items").value("Menu"))
			.andExpect(jsonPath("$.terms.send").value("Envoyer"));
	}

	/** Spec business-features, "Renamed term kept on a language change". */
	@Test
	void renamedTermIsKeptOnALanguageChange() throws Exception {
		String admin = adminToken();
		setLanguage(Language.DE);
		template(admin, "salon").andExpect(status().isOk());
		terms(admin, "Mitarbeiter", "Behandlungen", "Bestätigen").andExpect(status().isOk());

		save(admin, "{\"businessName\":\"Salon\",\"vatEnabled\":false,\"street\":\"Via 1\",\"postalCode\":\"6900\","
				+ "\"city\":\"Lugano\",\"language\":\"it\"}")
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.terms.waiter").value("Collaboratore"))
			.andExpect(jsonPath("$.terms.items").value("Behandlungen"))
			.andExpect(jsonPath("$.terms.send").value("Conferma"));
	}

	/** Spec localization, "Validation error in French". */
	@Test
	void invalidIbanIsRejectedInFrench() throws Exception {
		String admin = adminToken();
		setLanguage(Language.FR);

		save(admin, "{\"businessName\":\"Bistro\",\"vatEnabled\":false,\"iban\":\"CH00 1234\"}")
			.andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.detail").value("Saisie non valide"))
			.andExpect(jsonPath("$.errors.iban").value("IBAN suisse ou liechtensteinois non valide"));
	}

	/** Bean-validation messages come from the bundles in the business language too (design D3). */
	@Test
	void beanValidationMessageIsFrench() throws Exception {
		String admin = adminToken();
		setLanguage(Language.FR);

		template(admin, null).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.detail").value("Saisie non valide"));
		mvc.perform(post("/admin/orders/999999/void").header(HttpHeaders.AUTHORIZATION, bearer(admin))
			.contentType(MediaType.APPLICATION_JSON)
			.content("{\"reason\":\" \"}"))
			.andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.errors.reason").value("Un motif est obligatoire"));
	}

	@Test
	void unauthenticatedRequestIsAnsweredInTheBusinessLanguage() throws Exception {
		setLanguage(Language.IT);
		mvc.perform(get("/settings")).andExpect(status().isUnauthorized())
			.andExpect(jsonPath("$.detail").value("Accesso richiesto"));
	}

	private ResultActions save(String token, String body) throws Exception {
		return mvc.perform(put("/admin/settings").header(HttpHeaders.AUTHORIZATION, bearer(token))
			.contentType(MediaType.APPLICATION_JSON)
			.content(body));
	}

	private ResultActions terms(String token, String waiter, String items, String send) throws Exception {
		return mvc.perform(put("/admin/settings/terms").header(HttpHeaders.AUTHORIZATION, bearer(token))
			.contentType(MediaType.APPLICATION_JSON)
			.content(json("waiter", waiter, "items", items, "send", send)));
	}

	private ResultActions template(String token, String template) throws Exception {
		return mvc.perform(post("/admin/settings/template").header(HttpHeaders.AUTHORIZATION, bearer(token))
			.contentType(MediaType.APPLICATION_JSON)
			.content(json("template", template)));
	}

}
