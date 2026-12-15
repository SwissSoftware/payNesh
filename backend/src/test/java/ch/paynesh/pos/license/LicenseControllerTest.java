package ch.paynesh.pos.license;

import static org.hamcrest.Matchers.nullValue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.test.web.servlet.ResultActions;

import ch.paynesh.pos.support.IntegrationTest;

/** Spec trial-licensing, "Plan of a hosted business" and "Trial hint in the app" (design D5). */
class LicenseControllerTest extends IntegrationTest {

	private static final String URL = "https://paynesh.test/licence?b=baeren&t=x";

	@BeforeEach
	@AfterEach
	void noPlan() {
		jdbc.sql("DELETE FROM installation_license").update();
	}

	@Test
	void trialShowsLastDayRemainingDaysAndLink() throws Exception {
		clock.set("2027-03-19T10:00:00Z");
		String token = adminToken();
		plan("trial", "2027-03-31");

		license(token).andExpect(status().isOk())
			.andExpect(jsonPath("$.plan").value("trial"))
			.andExpect(jsonPath("$.validUntil").value("2027-03-31"))
			.andExpect(jsonPath("$.remainingDays").value(12))
			.andExpect(jsonPath("$.licenseUrl").value(URL));
	}

	@Test
	void daysAreCountedInLocalTimeAndNeverNegative() throws Exception {
		clock.set("2027-03-30T22:30:00Z"); // 31 March, 00:30 in Zurich
		String token = adminToken();
		plan("trial", "2027-03-31");
		license(token).andExpect(jsonPath("$.remainingDays").value(0));

		clock.set("2027-03-31T22:30:00Z"); // 1 April, 00:30: still usable until 05:00
		license(login("boss", "1111")).andExpect(jsonPath("$.remainingDays").value(0));
	}

	@Test
	void unlimitedLicenceHasNoLastDay() throws Exception {
		String token = adminToken();
		plan("licensed", null);

		license(token).andExpect(status().isOk())
			.andExpect(jsonPath("$.plan").value("licensed"))
			.andExpect(jsonPath("$.validUntil").value(nullValue()))
			.andExpect(jsonPath("$.remainingDays").value(nullValue()));
	}

	@Test
	void onSiteInstallationHasNoPlan() throws Exception {
		license(adminToken()).andExpect(status().isOk())
			.andExpect(jsonPath("$.plan").value(nullValue()))
			.andExpect(jsonPath("$.licenseUrl").value(nullValue()));
	}

	@Test
	void waitersMayNotReadIt() throws Exception {
		license(waiterToken()).andExpect(status().isForbidden());
	}

	@Test
	void aChangedRowIsVisibleAtOnce() throws Exception {
		String token = adminToken();
		plan("trial", "2099-01-01");
		license(token).andExpect(jsonPath("$.plan").value("trial"));

		jdbc.sql("UPDATE installation_license SET plan = 'licensed', valid_until = NULL").update();

		license(token).andExpect(jsonPath("$.plan").value("licensed"));
	}

	private ResultActions license(String token) throws Exception {
		return mvc.perform(get("/admin/license").header("Authorization", bearer(token)));
	}

	private void plan(String plan, String validUntil) {
		jdbc.sql("INSERT INTO installation_license (plan, valid_until, license_url) VALUES (?, ?::date, ?)")
			.params(plan, validUntil, URL)
			.update();
	}

}
