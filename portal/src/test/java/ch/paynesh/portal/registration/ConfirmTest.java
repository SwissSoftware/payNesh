package ch.paynesh.portal.registration;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.io.IOException;
import java.time.Duration;
import java.util.List;
import java.util.Properties;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.test.web.servlet.ResultActions;

import ch.paynesh.portal.support.PortalTest;

/** Spec self-registration: "E-mail confirmation", "Admin PIN chosen by the registrant", progress and retention. */
@ExtendWith(OutputCaptureExtension.class)
class ConfirmTest extends PortalTest {

	@Autowired
	RegistrationService service;

	@Autowired
	PinHasher pins;

	@Test
	void openingTheLinkDoesNotConfirm() throws Exception {
		String link = registered("baeren", "anna@example.com");

		assertThat(html(page(link).andExpect(status().isOk()))).contains("Wählen Sie Ihre PIN");
		page(link);

		assertThat(stateOf("baeren")).isEqualTo("submitted");
		confirm(link, "482913", "482913").andExpect(status().is3xxRedirection());
		assertThat(stateOf("baeren")).isEqualTo("confirmed");
	}

	@Test
	void theLinkConfirmsOnlyOnce() throws Exception {
		String link = registered("baeren", "anna@example.com");
		confirm(link, "482913", "482913");
		String hash = pinHash();

		confirm(link, "999999", "999999").andExpect(status().is3xxRedirection());

		assertThat(pinHash()).isEqualTo(hash);
	}

	@Test
	void anExpiredLinkFreesTheCode() throws Exception {
		String link = registered("baeren", "anna@example.com");
		clock.advance(Duration.ofHours(48));

		assertThat(html(page(link).andExpect(status().isGone()))).contains("Dieser Link ist abgelaufen")
			.contains("href=\"/register?lang=de\"");
		confirm(link, "482913", "482913");
		assertThat(stateOf("baeren")).isEqualTo("expired");

		registered("baeren", "peter@example.com");
	}

	@Test
	void theLinkWorksUntilTheEndOfTheTwoDays() throws Exception {
		String link = registered("baeren", "anna@example.com");
		clock.advance(Duration.ofHours(48).minusMinutes(1));
		confirm(link, "482913", "482913");
		assertThat(stateOf("baeren")).isEqualTo("confirmed");
	}

	@Test
	void anUnknownLinkShowsThatItIsNotValid() throws Exception {
		assertThat(html(page("/confirm?t=nothing&lang=en").andExpect(status().isNotFound())))
			.contains("This page does not exist");
	}

	@Test
	void differentPinsAreReported() throws Exception {
		String link = registered("baeren", "anna@example.com");
		assertThat(html(confirm(link, "482913", "482914").andExpect(status().isBadRequest())))
			.contains("Die beiden PINs stimmen nicht überein")
			.doesNotContain("482913");
		assertThat(stateOf("baeren")).isEqualTo("submitted");
	}

	@ParameterizedTest
	@ValueSource(strings = { "", "12345", "123456789", "12345a", "١٢٣٤٥٦" })
	void pinsOfOtherLengthsOrCharactersAreReported(String pin) throws Exception {
		String link = registered("baeren", "anna@example.com");
		assertThat(html(confirm(link, pin, pin).andExpect(status().isBadRequest()))).contains("6 bis 8 Ziffern haben");
	}

	@Test
	void thePinIsOnlyStoredAsHashAndInNoEMailOrLog(CapturedOutput output) throws Exception {
		confirmed("baeren", "anna@example.com");
		ready("baeren", "2099-01-01");

		assertThat(mails()).isNotEmpty()
			.allSatisfy(mail -> assertThat(mail.subject() + mail.text() + mail.html()).doesNotContain("482913"));
		assertThat(output.getAll()).doesNotContain("482913");
		assertThat(jdbc.sql("SELECT row_to_json(r)::text FROM registration r").query(String.class).single())
			.doesNotContain("482913")
			.contains("\"pin_hash\":null");
	}

	/** The same file is checked in backend/ (design D4). */
	@Test
	void pinHashesHaveTheSettingsTheInstallationExpects() throws IOException {
		var vector = new Properties();
		try (var in = getClass().getResourceAsStream("/pin-hash-vector.properties")) {
			vector.load(in);
		}
		String hash = vector.getProperty("hash");

		assertThat(pins.matches(vector.getProperty("pin"), hash)).isTrue();
		assertThat(settingsOf(pins.hash("482913"))).isEqualTo(settingsOf(hash));
	}

	private static List<String> settingsOf(String hash) {
		return List.of(hash.split("\\$")).subList(1, 4);
	}

	@ParameterizedTest
	@CsvSource({ "confirmed,wird eingerichtet,true", "provisioning,wird eingerichtet,true",
			"waiting,folgt später,false", "failed,dauert länger,false" })
	void theLinkShowsTheProgress(String status, String text, boolean refreshes) throws Exception {
		String link = confirmed("baeren", "anna@example.com");
		jdbc.sql("UPDATE registration SET status = ?").param(status).update();

		String page = html(page(link).andExpect(status().isOk()));

		assertThat(page).contains(text);
		assertThat(page.contains("http-equiv=\"refresh\"")).isEqualTo(refreshes);
	}

	@Test
	void theReadyPageLinksTheInstallation() throws Exception {
		String link = confirmed("baeren", "anna@example.com");
		ready("baeren", "2099-01-01");

		assertThat(html(page(link))).contains("Ihre Installation ist bereit")
			.contains("href=\"https://baeren.paynesh.test/\"");
	}

	@Test
	void unconfirmedRegistrationsAreDeletedAfterSevenDaysWithTheirEMails() throws Exception {
		registered("baeren", "anna@example.com");
		confirmed("tanne", "eva@example.com");
		smtp.refuse(true);
		mvc.perform(form("linde", "peter@example.com"));
		sender.sendDue();

		clock.advance(Duration.ofDays(7).minusMinutes(1));
		service.deleteOld();
		assertThat(count("registration")).isEqualTo(3);

		clock.advance(Duration.ofMinutes(1));
		service.deleteOld();
		assertThat(jdbc.sql("SELECT code FROM registration").query(String.class).list()).containsExactly("tanne");
		assertThat(jdbc.sql("SELECT count(*) FROM outbox WHERE recipient = 'peter@example.com'").query(Long.class).single())
			.isZero();
	}

	private long count(String table) {
		return jdbc.sql("SELECT count(*) FROM " + table).query(Long.class).single();
	}

	private String pinHash() {
		return jdbc.sql("SELECT pin_hash FROM registration").query(String.class).single();
	}

	private ResultActions confirm(String link, String pin, String repeat) throws Exception {
		return mvc.perform(post("/confirm").param("t", param(link, "t"))
			.param("lang", "de")
			.param("pin", pin)
			.param("pinRepeat", repeat));
	}

}
