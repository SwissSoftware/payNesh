package ch.paynesh.portal.registration;

import java.time.LocalDate;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import ch.paynesh.portal.PortalProperties;
import ch.paynesh.portal.common.Texts;
import ch.paynesh.portal.licence.LicenceLinks;
import ch.paynesh.portal.mail.Mail;
import ch.paynesh.portal.mail.Outbox;

/**
 * E-mails about what {@code signup.sh} did with a confirmed registration: waiting, ready, or failed. The script only
 * changes the state; the keys of the {@link Outbox} make each e-mail unique, so looking again is harmless.
 */
@Component
public class ProvisioningMails {

	private final JdbcClient jdbc;

	private final Outbox outbox;

	private final Texts texts;

	private final LicenceLinks links;

	private final PortalProperties properties;

	ProvisioningMails(JdbcClient jdbc, Outbox outbox, Texts texts, LicenceLinks links, PortalProperties properties) {
		this.jdbc = jdbc;
		this.outbox = outbox;
		this.texts = texts;
		this.links = links;
		this.properties = properties;
	}

	@Scheduled(fixedDelayString = "PT10S")
	@Transactional
	public void announce() {
		// Registrations whose e-mail about the current state exists already are left out.
		for (Registration r : jdbc.sql("SELECT " + Registration.COLUMNS + """
				 FROM registration r WHERE status IN ('waiting', 'ready', 'failed') AND NOT EXISTS (
				    SELECT 1 FROM outbox o WHERE o.dedup_key = r.status || ':' || r.id || ':' || r.failures)
				ORDER BY id""").query(Registration.class).list()) {
			switch (r.status()) {
				case "waiting" -> waiting(r);
				case "ready" -> ready(r);
				default -> failed(r);
			}
		}
	}

	private void waiting(Registration r) {
		toRegistrant(r, "waiting", r.code());
		toOperator(r, "Registration waiting: " + r.code(), """
				%s

				A limit is reached (POS_SIGNUP_MAX_ACTIVE or POS_SIGNUP_MAX_PER_DAY). The installation is created as
				soon as the limit allows it. Nothing has to be done.
				""");
	}

	private void ready(Registration r) {
		record Hosted(LocalDate validUntil, int licenseLinkVersion) {
		}
		Hosted hosted = jdbc.sql("SELECT valid_until, license_link_version FROM hosted_business WHERE code = ?")
			.param(r.code())
			.query(Hosted.class)
			.optional()
			.orElse(null);
		if (hosted == null || hosted.validUntil() == null) {
			return; // not mirrored yet
		}
		toRegistrant(r, "access", r.businessName(), properties.businessUrl(r.code()), r.code(),
				r.lang().format(hosted.validUntil()), links.link(r.code(), hosted.licenseLinkVersion(), r.lang()));
		toOperator(r, "New trial: " + r.code(), "%s\n\nThe trial runs until " + hosted.validUntil() + ".\n");
	}

	private void failed(Registration r) {
		toRegistrant(r, "delayed", r.code());
		toOperator(r, "Registration failed: " + r.code(), """
				%s

				Creating the installation failed twice:
				""" + String.valueOf(r.failureReason()).replace("%", "%%") + """


				Fix the cause on the server, then run:
				./signup.sh retry\s""" + r.code() + "\n");
	}

	private void toRegistrant(Registration r, String kind, Object... args) {
		outbox.add(r.status() + ":" + r.id() + ":" + r.failures(), r.id(), r.email(),
				new Mail(texts.get(r.lang(), "mail." + kind + ".subject", args),
						texts.get(r.lang(), "mail." + kind + ".body", args)));
	}

	/** {@code body} contains {@code %s} for the details of the registration. */
	private void toOperator(Registration r, String subject, String body) {
		String details = "Business: %s (%s)\nAddress: %s\nContact: %s, %s, %s\nLanguage: %s".formatted(r.businessName(),
				r.code(), properties.businessUrl(r.code()), r.contactName(), r.email(),
				r.phone() == null ? "no phone" : r.phone(), r.language());
		outbox.add("operator-" + r.status() + ":" + r.id() + ":" + r.failures(), r.id(), properties.operatorEmail(),
				new Mail(subject, body.formatted(details)));
	}

}
