package ch.paynesh.portal.registration;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import ch.paynesh.portal.support.FakeSmtpServer.Received;
import ch.paynesh.portal.support.PortalTest;

/** Spec self-registration: "Automatic provisioning", "Capacity limits" and "Failed provisioning", the e-mails. */
class ProvisioningMailsTest extends PortalTest {

	@Autowired
	ProvisioningMails mails;

	@Test
	void theAccessEMailNamesEverythingNeededToStart() throws Exception {
		confirmed("baeren", "anna@example.com", "language", "fr");
		ready("baeren", "2027-03-31");

		List<Received> sent = announced();

		assertThat(sent).hasSize(2);
		Received access = to("anna@example.com", sent);
		assertThat(access.subject()).isEqualTo("Votre installation paynesh est prête");
		assertThat(access.text()).contains("Restaurant Bären")
			.contains("https://baeren.paynesh.test/")
			.contains("Code de l’établissement: baeren")
			.contains("Nom d’utilisateur: admin")
			.contains("31 mars 2027")
			.contains("App Store")
			.contains("https://paynesh.test/licence?b=baeren&t=");
		Received operator = to("operator@paynesh.test", sent);
		assertThat(operator.subject()).isEqualTo("New trial: baeren");
		assertThat(operator.text()).contains("Anna Müller").contains("anna@example.com").contains("2027-03-31");
		assertThat(announced()).isEmpty();
	}

	@Test
	void aWaitingRegistrationIsAnnouncedToBoth() throws Exception {
		confirmed("baeren", "anna@example.com");
		state("waiting");

		List<Received> sent = announced();

		assertThat(to("anna@example.com", sent).subject()).isEqualTo("Ihre paynesh-Installation folgt später");
		assertThat(to("operator@paynesh.test", sent).subject()).isEqualTo("Registration waiting: baeren");
		assertThat(announced()).isEmpty();
	}

	@Test
	void everyFailedRoundIsAnnouncedWithTheReason() throws Exception {
		confirmed("baeren", "anna@example.com");
		jdbc.sql("UPDATE registration SET status = 'failed', failures = 1, failure_reason = 'disk 100% full'").update();

		List<Received> sent = announced();

		assertThat(to("anna@example.com", sent).subject()).isEqualTo("Die Einrichtung von paynesh dauert länger");
		assertThat(to("anna@example.com", sent).text()).doesNotContain("disk");
		assertThat(to("operator@paynesh.test", sent)).satisfies(m -> assertThat(m.subject() + m.text())
			.contains("Registration failed: baeren").contains("disk 100% full").contains("./signup.sh retry baeren"));

		jdbc.sql("UPDATE registration SET failures = 2").update();
		assertThat(announced()).hasSize(2);
	}

	private List<Received> announced() {
		mails.announce();
		smtp.received().clear();
		return List.copyOf(mails());
	}

	private void state(String status) {
		jdbc.sql("UPDATE registration SET status = ?").param(status).update();
	}

	private static Received to(String address, List<Received> sent) {
		return sent.stream().filter(m -> m.to().equals(address)).findFirst().orElseThrow();
	}

}
