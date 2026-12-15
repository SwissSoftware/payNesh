package ch.paynesh.portal.mail;

import java.sql.Timestamp;
import java.time.Clock;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Component;

/**
 * Stores e-mails in the transaction of the event they belong to (design D9); {@link OutboxSender} sends them. The key
 * names the event, e.g. {@code trial-7:baeren:2027-03-31}: a second e-mail with the same key is ignored.
 */
@Component
public class Outbox {

	private final JdbcClient jdbc;

	private final Clock clock;

	Outbox(JdbcClient jdbc, Clock clock) {
		this.jdbc = jdbc;
		this.clock = clock;
	}

	/** @param registrationId the registration whose deletion also deletes this e-mail, or null */
	public void add(String key, Long registrationId, String recipient, Mail mail) {
		Timestamp now = Timestamp.from(clock.instant());
		jdbc.sql("""
				INSERT INTO outbox (dedup_key, registration_id, recipient, subject, body, created_at, next_attempt_at)
				VALUES (?, ?, ?, ?, ?, ?, ?) ON CONFLICT (dedup_key) DO NOTHING""")
			.params(key, registrationId, recipient, mail.subject(), mail.body(), now, now)
			.update();
	}

}
