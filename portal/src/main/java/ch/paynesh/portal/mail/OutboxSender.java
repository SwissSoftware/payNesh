package ch.paynesh.portal.mail;

import java.sql.Timestamp;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.List;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.mail.MailException;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import ch.paynesh.portal.PortalProperties;
import jakarta.mail.MessagingException;
import jakarta.mail.internet.MimeMessage;

/** Sends the e-mails of the {@link Outbox}; after a failure again with increasing delays for up to a day (D9). */
@Component
public class OutboxSender {

	static final Duration GIVE_UP_AFTER = Duration.ofHours(24);

	private static final Duration MAX_DELAY = Duration.ofHours(4);

	private static final Logger log = LoggerFactory.getLogger(OutboxSender.class);

	private final JdbcClient jdbc;

	private final JavaMailSender sender;

	private final PortalProperties properties;

	private final Clock clock;

	OutboxSender(JdbcClient jdbc, JavaMailSender sender, PortalProperties properties, Clock clock) {
		this.jdbc = jdbc;
		this.sender = sender;
		this.properties = properties;
		this.clock = clock;
	}

	private record Due(long id, String dedupKey, String recipient, String subject, String body, int attempts,
			Instant createdAt) {
	}

	@Scheduled(fixedDelayString = "PT5S")
	public void sendDue() {
		List<Due> due = jdbc.sql("""
				SELECT id, dedup_key, recipient, subject, body, attempts, created_at FROM outbox
				WHERE sent_at IS NULL AND given_up_at IS NULL AND next_attempt_at <= ? ORDER BY id LIMIT 50""")
			.param(Timestamp.from(clock.instant()))
			.query(Due.class)
			.list();
		for (Due mail : due) {
			send(mail);
		}
	}

	private void send(Due mail) {
		Instant now = clock.instant();
		try {
			sender.send(message(mail));
		}
		catch (MailException | MessagingException ex) {
			Duration delay = Duration.ofMinutes(1L << Math.min(mail.attempts(), 10));
			Instant next = now.plus(delay.compareTo(MAX_DELAY) > 0 ? MAX_DELAY : delay);
			boolean giveUp = next.isAfter(mail.createdAt().plus(GIVE_UP_AFTER));
			// The key names kind and business but no address or token.
			log.warn("E-mail {} not sent{}: {}", mail.dedupKey(), giveUp ? ", given up" : "", ex.getMessage());
			jdbc.sql("UPDATE outbox SET attempts = attempts + 1, next_attempt_at = ?, given_up_at = ? WHERE id = ?")
				.params(Timestamp.from(next), giveUp ? Timestamp.from(now) : null, mail.id())
				.update();
			return;
		}
		jdbc.sql("""
				UPDATE outbox SET sent_at = ?, attempts = attempts + 1, recipient = NULL, subject = NULL, body = NULL
				WHERE id = ?""").params(Timestamp.from(now), mail.id()).update();
	}

	private MimeMessage message(Due due) throws MessagingException {
		MimeMessage message = sender.createMimeMessage();
		var helper = new MimeMessageHelper(message, true, "UTF-8");
		helper.setFrom(properties.mailFrom());
		helper.setTo(due.recipient());
		helper.setSubject(due.subject());
		helper.setText(due.body(), new Mail(due.subject(), due.body()).html(properties.domain()));
		message.setHeader("Auto-Submitted", "auto-generated");
		return message;
	}

}
