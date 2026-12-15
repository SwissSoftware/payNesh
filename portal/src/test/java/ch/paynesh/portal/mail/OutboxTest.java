package ch.paynesh.portal.mail;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Duration;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import ch.paynesh.portal.support.PortalTest;

/** Design D9. */
class OutboxTest extends PortalTest {

	@Autowired
	Outbox outbox;

	private final Mail mail = new Mail("Grüsse", "Guten Tag\n\nhttps://baeren.paynesh.test/\n\n<b>Ende</b>\nhttps://evil.example/x");

	@Test
	void sendsTextAndSimpleHtmlOnceAndForgetsTheContent() {
		outbox.add("k:1", null, "anna@example.com", mail);
		outbox.add("k:1", null, "anna@example.com", mail);

		assertThat(mails()).singleElement().satisfies(m -> {
			assertThat(m.to()).isEqualTo("anna@example.com");
			assertThat(m.from()).isEqualTo("paynesh <noreply@paynesh.test>");
			assertThat(m.subject()).isEqualTo("Grüsse");
			assertThat(m.text()).contains("https://baeren.paynesh.test/");
			// Only addresses of the own domain become links, and markup stays text.
			assertThat(m.html()).contains("<a href=\"https://baeren.paynesh.test/\">")
				.contains("&lt;b&gt;Ende")
				.doesNotContain("href=\"https://evil")
				.doesNotContain("<img");
		});
		outbox.add("k:1", null, "anna@example.com", mail);
		assertThat(mails()).hasSize(1);
		assertThat(jdbc.sql("SELECT coalesce(recipient, subject, body, 'nothing') FROM outbox").query(String.class).list())
			.containsExactly("nothing");
	}

	@Test
	void triesAgainWithIncreasingDelaysAfterAFailure() {
		smtp.refuse(true);
		outbox.add("k:1", null, "anna@example.com", mail);
		assertThat(mails()).isEmpty();
		smtp.refuse(false);

		clock.advance(Duration.ofSeconds(59));
		assertThat(mails()).isEmpty();
		clock.advance(Duration.ofSeconds(1));
		assertThat(mails()).hasSize(1);
		assertThat(jdbc.sql("SELECT attempts FROM outbox").query(Integer.class).single()).isEqualTo(2);
	}

	@Test
	void givesUpAfterADay() {
		smtp.refuse(true);
		outbox.add("k:1", null, "anna@example.com", mail);
		for (int i = 0; i < 48; i++) {
			mails();
			clock.advance(Duration.ofMinutes(30));
		}
		assertThat(jdbc.sql("SELECT given_up_at IS NOT NULL FROM outbox").query(Boolean.class).single()).isTrue();
		smtp.refuse(false);
		clock.advance(Duration.ofDays(1));
		assertThat(mails()).isEmpty();
	}

	@Test
	void oneFailingEMailDoesNotStopTheOthers() {
		outbox.add("k:1", null, "not an address", mail);
		outbox.add("k:2", null, "anna@example.com", mail);
		assertThat(mails()).hasSize(1);
	}

}
