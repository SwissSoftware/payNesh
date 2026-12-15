package ch.paynesh.portal.licence;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import ch.paynesh.portal.support.FakeSmtpServer.Received;
import ch.paynesh.portal.support.PortalTest;

/** Spec trial-licensing: "Reminder e-mails", "Licence activation by the operator" and "End of a licence". */
class LicenceRemindersTest extends PortalTest {

	@Autowired
	LicenceReminders reminders;

	private void trial(String lastDay) throws Exception {
		confirmed("baeren", "anna@example.com");
		ready("baeren", lastDay);
		mails();
		smtp.received().clear();
	}

	private List<Received> on(String day) {
		clock.set(day + "T08:00:00Z");
		smtp.received().clear();
		reminders.send();
		reminders.send();
		return List.copyOf(mails());
	}

	@Test
	void remindsSevenDaysAndOneDayBeforeTheEndAndTellsTheEnd() throws Exception {
		trial("2099-03-31");

		assertThat(on("2099-03-23")).isEmpty();
		assertThat(on("2099-03-24")).singleElement().satisfies(m -> {
			assertThat(m.to()).isEqualTo("anna@example.com");
			assertThat(m.subject()).isEqualTo("Ihre Testphase von paynesh endet am 31. März 2099");
			assertThat(m.text()).contains("Es bleiben 7 Tage")
				.contains("exportieren Sie vor Ablauf")
				.contains("https://paynesh.test/licence?b=baeren&t=");
		});
		assertThat(on("2099-03-25")).isEmpty();
		assertThat(on("2099-03-30")).singleElement()
			.satisfies(m -> assertThat(m.text()).contains("Es bleibt 1 Tag"));
		assertThat(on("2099-03-31")).isEmpty();

		mirror("baeren", "trial", "2099-03-31", "trial-ended");
		assertThat(on("2099-04-01")).singleElement().satisfies(m -> {
			assertThat(m.subject()).isEqualTo("Ihre Testphase von paynesh ist beendet");
			assertThat(m.text()).contains("https://paynesh.test/licence?b=baeren&t=");
		});
		assertThat(on("2099-04-02")).isEmpty();
	}

	@Test
	void anExtensionStartsTheRemindersAgain() throws Exception {
		trial("2099-03-31");
		assertThat(on("2099-03-24")).hasSize(1);

		mirror("baeren", "trial", "2099-04-14", "active");
		assertThat(on("2099-03-25")).isEmpty();
		assertThat(on("2099-04-07")).singleElement()
			.satisfies(m -> assertThat(m.text()).contains("14. April 2099"));
	}

	@Test
	void anActivatedLicenceIsConfirmedClosesTheRequestAndStopsReminders() throws Exception {
		trial("2099-03-31");
		request("trial", "2099-03-31");
		mirror("baeren", "licensed", "2100-03-31", "active");

		assertThat(on("2099-03-24")).singleElement().satisfies(m -> {
			assertThat(m.subject()).isEqualTo("Ihre paynesh-Lizenz ist aktiv");
			assertThat(m.text()).contains("31. März 2100").contains("https://baeren.paynesh.test/");
		});
		assertThat(jdbc.sql("SELECT status FROM licence_request").query(String.class).single()).isEqualTo("closed");
		assertThat(on("2099-03-30")).isEmpty();

		// A new request for an extension stays open until the licence changes again.
		request("licensed", "2100-03-31");
		on("2099-04-01");
		assertThat(jdbc.sql("SELECT count(*) FROM licence_request WHERE status = 'open'").query(Long.class).single())
			.isOne();
		mirror("baeren", "licensed", null, "active");
		assertThat(on("2099-04-02")).singleElement()
			.satisfies(m -> assertThat(m.text()).contains("Sie hat kein Enddatum"));
		assertThat(jdbc.sql("SELECT count(*) FROM licence_request WHERE status = 'open'").query(Long.class).single())
			.isZero();
	}

	/** Also for a business created by hand, which has no contact. The state never changes here. */
	@Test
	void theOperatorIsInformedAboutTheEndOfALicenceAndNothingIsSuspended() {
		mirror("sonne", "licensed", "2099-06-30", "active");

		assertThat(on("2099-05-30")).isEmpty();
		assertThat(on("2099-05-31")).singleElement().satisfies(m -> {
			assertThat(m.to()).isEqualTo("operator@paynesh.test");
			assertThat(m.subject()).isEqualTo("Licence ends soon: sonne");
			assertThat(m.text()).contains("ends on 2099-06-30").contains("./tenant.sh license sonne");
		});
		assertThat(on("2099-06-23")).hasSize(1);
		assertThat(on("2099-06-30")).isEmpty();
		assertThat(on("2099-07-01")).singleElement()
			.satisfies(m -> assertThat(m.subject()).isEqualTo("Licence ended: sonne"));
		assertThat(on("2099-07-02")).isEmpty();
		assertThat(jdbc.sql("SELECT state FROM hosted_business").query(String.class).single()).isEqualTo("active");
	}

	@Test
	void unlimitedLicencesAndSuspendedTrialsGetNothing() throws Exception {
		mirror("sonne", "licensed", null, "active");
		trial("2099-03-31");
		mirror("baeren", "trial", "2099-03-31", "suspended");
		assertThat(on("2099-03-24")).isEmpty();
	}

	private void request(String plan, String until) {
		jdbc.sql("""
				INSERT INTO licence_request (code, billing_name, billing_address, contact, language, plan_before,
				    valid_until_before, created_at, updated_at)
				VALUES ('baeren', 'n', 'a', 'c', 'de', ?, ?::date, now(), now())""").params(plan, until).update();
	}

}
