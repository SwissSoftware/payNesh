package ch.paynesh.portal.registration;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;

import ch.paynesh.portal.support.PortalTest;

/**
 * Spec self-registration: "Public registration form", "Choice of the business code", "Language of the registration",
 * "One trial per e-mail address" and "Protection against automated registrations".
 */
class RegisterTest extends PortalTest {

	@Test
	void aCompleteRegistrationSendsAConfirmationAndCreatesNothing() throws Exception {
		String page = html(mvc.perform(form("baeren", "Anna@Example.com")).andExpect(status().isOk()));

		assertThat(page).contains("Prüfen Sie Ihre E-Mails").contains("noreply@paynesh.test");
		assertThat(mails()).singleElement().satisfies(mail -> {
			assertThat(mail.to()).isEqualTo("anna@example.com");
			assertThat(mail.subject()).isEqualTo("Bestätigen Sie Ihre Registrierung");
			assertThat(mail.text()).contains("baeren").contains("https://paynesh.test/confirm?t=");
			// It may reach someone who did not register: nothing else the visitor typed is repeated.
			assertThat(mail.text()).doesNotContain("Anna").doesNotContain("Restaurant");
			assertThat(mail.html()).contains("<a href=\"https://paynesh.test/confirm?t=");
		});
		assertThat(stateOf("baeren")).isEqualTo("submitted");
		assertThat(jdbc.sql("SELECT terms_version || ':' || (terms_accepted_at IS NOT NULL) FROM registration")
			.query(String.class)
			.single()).isEqualTo("2027-01:true");
	}

	@Test
	void theFormLinksTermsAndPrivacyPolicy() throws Exception {
		assertThat(html(page("/register"))).contains("href=\"https://paynesh.test/terms\"")
			.contains("href=\"https://paynesh.test/privacy\"");
	}

	@Test
	void withoutAcceptedTermsTheOtherEntriesAreKeptAndNothingIsSent() throws Exception {
		String page = html(
				mvc.perform(form("baeren", "anna@example.com", "accept", null)).andExpect(status().isBadRequest()));

		assertThat(page).contains("Bitte akzeptieren Sie")
			.contains("value=\"Restaurant Bären\"")
			.contains("value=\"baeren\"")
			.contains("value=\"Anna Müller\"")
			.contains("value=\"anna@example.com\"")
			.contains("value=\"+41 31 000 00 00\"");
		assertThat(mails()).isEmpty();
	}

	@ParameterizedTest
	@ValueSource(strings = { "Bar\nEck", "Bar $HOME", "Bar \\ Eck", "Bar \"Eck\"", "Bar # Eck", "..." })
	void anUnsafeNameIsRejectedWithTheAllowedCharacters(String name) throws Exception {
		assertThat(html(mvc.perform(form("baeren", "anna@example.com", "businessName", name))
			.andExpect(status().isBadRequest()))).contains("Erlaubt sind höchstens 80 Buchstaben");
		assertThat(mails()).isEmpty();
	}

	@Test
	void theCodeIsSuggestedFromTheName() throws Exception {
		mvc.perform(get("/register/code").param("name", "Restaurant Bären"))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.code").value("restaurant-baeren"));
		// Without the page's script, the suggestion appears after sending.
		assertThat(html(mvc.perform(form("", "anna@example.com")).andExpect(status().isBadRequest())))
			.contains("value=\"restaurant-baeren\"");
		// A taken suggestion gets a number.
		jdbc.sql("INSERT INTO known_code VALUES ('restaurant-baeren')").update();
		mvc.perform(get("/register/code").param("name", "Restaurant Bären"))
			.andExpect(jsonPath("$.code").value("restaurant-baeren-2"));
	}

	@ParameterizedTest
	@CsvSource(delimiter = '|', value = { "Café de l’Étoile|cafe-de-letoile", "3 Könige|koenige", "42|''",
			"Gasthof & Hotel zum Goldenen Löwen Bern|gasthof-hotel-zum-goldenen-loe" })
	void suggestionsFollowTheRulesForCodes(String name, String code) {
		assertThat(BusinessCodes.fromName(name, 30)).isEqualTo(code);
	}

	@ParameterizedTest
	@ValueSource(strings = { "baeren", "www", "paynesh", "linde" })
	void usedReservedAndPendingCodesAreNotAvailable(String code) throws Exception {
		jdbc.sql("INSERT INTO known_code VALUES ('baeren')").update();
		registered("linde", "first@example.com");

		assertThat(html(mvc.perform(form(code, "anna@example.com")).andExpect(status().isBadRequest())))
			.contains("Dieser Code ist nicht verfügbar")
			.contains("value=\"anna@example.com\"");
		assertThat(mails()).hasSize(1);
	}

	@ParameterizedTest
	@ValueSource(strings = { "ab", "1bar", "Bären", "bar_eck", "bar-", "a123456789012345678901234567890" })
	void invalidCodesAreRejected(String code) throws Exception {
		assertThat(html(mvc.perform(form(code, "anna@example.com")).andExpect(status().isBadRequest())))
			.contains("3 bis 30 Kleinbuchstaben");
	}

	@ParameterizedTest
	@ValueSource(strings = { "", "anna", "anna@example", "a b@example.com", "anna@example.com\nBcc: x@example.com",
			"<a@example.com>" })
	void invalidAddressesAreRejected(String email) throws Exception {
		mvc.perform(form("baeren", email)).andExpect(status().isBadRequest());
		assertThat(mails()).isEmpty();
	}

	/** Names are shown in e-mails and must not look like an address. */
	@Test
	void aContactNameThatLooksLikeALinkIsRejected() throws Exception {
		mvc.perform(form("baeren", "anna@example.com", "contactName", "Win at evil.example/x"))
			.andExpect(status().isBadRequest());
	}

	@Test
	void pagesStartInTheBrowserLanguageOrEnglishAndCanBeSwitched() throws Exception {
		mvc.perform(get("/register").header("Accept-Language", "it-CH,it;q=0.9"))
			.andExpect(content().string(org.hamcrest.Matchers.containsString("<html lang=\"it\">")));
		mvc.perform(get("/register").header("Accept-Language", "pt"))
			.andExpect(content().string(org.hamcrest.Matchers.containsString("<html lang=\"en\">")));
		String french = html(
				mvc.perform(get("/register").param("lang", "fr").header("Accept-Language", "it")));
		assertThat(french).contains("<html lang=\"fr\">")
			.contains("<option value=\"fr\" selected=\"selected\">")
			.contains("href=\"/register?lang=es\"");
	}

	@Test
	void theChosenLanguageIsUsedForEMailsAndTheInstallation() throws Exception {
		mvc.perform(form("baeren", "anna@example.com", "language", "fr")).andExpect(status().isOk());

		assertThat(mails().getFirst().subject()).isEqualTo("Confirmez votre inscription");
		assertThat(jdbc.sql("SELECT language FROM registration").query(String.class).single()).isEqualTo("fr");
	}

	@Test
	void aKnownAddressGetsTheSamePageAndAnEMailNamingItsBusiness() throws Exception {
		confirmed("baeren", "anna@example.com");
		ready("baeren", "2099-01-01");
		int before = mails().size();

		String known = html(mvc.perform(form("linde", "ANNA@example.com")).andExpect(status().isOk()));
		String unknown = html(mvc.perform(form("tanne", "peter@example.com")).andExpect(status().isOk()));

		assertThat(known).isEqualTo(unknown);
		var mail = mails().get(before);
		assertThat(mail.to()).isEqualTo("anna@example.com");
		assertThat(mail.text()).contains("https://baeren.paynesh.test/").doesNotContain("/confirm").doesNotContain("linde");
		assertThat(jdbc.sql("SELECT count(*) FROM registration WHERE email = 'anna@example.com'")
			.query(Long.class)
			.single()).isOne();

		// The notice is sent once per day.
		mvc.perform(form("linde", "anna@example.com"));
		assertThat(mails()).hasSize(before + 2);
	}

	/** Someone who mistyped the code can start again; the first code is free then and its link is dead. */
	@Test
	void aNewRegistrationReplacesAnUnconfirmedOne() throws Exception {
		String first = registered("baern", "anna@example.com");
		registered("baeren", "anna@example.com");

		page(first).andExpect(status().isNotFound());
		registered("baern", "peter@example.com");
	}

	@Test
	void theSixthRegistrationWithinAnHourIsRejected() throws Exception {
		for (int i = 1; i <= 5; i++) {
			mvc.perform(form("betrieb-" + i, "a" + i + "@example.com")).andExpect(status().isOk());
		}
		assertThat(html(mvc.perform(form("betrieb-6", "a6@example.com")).andExpect(status().isTooManyRequests())))
			.contains("Zu viele Anfragen");
		assertThat(mails()).hasSize(5);

		mvc.perform(form("betrieb-6", "a6@example.com").with(r -> {
			r.setRemoteAddr("198.51.100.7");
			return r;
		})).andExpect(status().isOk());
		clock.advance(Duration.ofMinutes(61));
		mvc.perform(form("betrieb-7", "a7@example.com")).andExpect(status().isOk());
	}

	@Test
	void aFilledHiddenFieldIsDiscardedWithTheUsualPage() throws Exception {
		String page = html(mvc.perform(form("baeren", "bot@example.com", "website", "http://x")).andExpect(status().isOk()));

		assertThat(page).contains("Prüfen Sie Ihre E-Mails");
		assertThat(mails()).isEmpty();
		assertThat(jdbc.sql("SELECT count(*) FROM registration").query(Long.class).single()).isZero();
	}

	@Test
	void theAppCanAskWhetherRegistrationIsOn() throws Exception {
		mvc.perform(get("/signup-info").header("Origin", "http://localhost:5173"))
			.andExpect(status().isOk())
			.andExpect(header().string("Access-Control-Allow-Origin", "*"))
			.andExpect(jsonPath("$.enabled").value(true));
	}

	@Test
	void theHealthCheckAnswers() throws Exception {
		page("/health").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("UP"));
	}

}
