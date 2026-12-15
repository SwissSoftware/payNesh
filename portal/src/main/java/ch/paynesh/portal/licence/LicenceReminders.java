package ch.paynesh.portal.licence;

import java.time.Clock;
import java.time.LocalDate;
import java.time.temporal.ChronoUnit;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import ch.paynesh.portal.PortalProperties;
import ch.paynesh.portal.common.Texts;
import ch.paynesh.portal.mail.Mail;
import ch.paynesh.portal.mail.Outbox;

/**
 * E-mails that depend on plan and last day of the mirrored businesses (spec trial-licensing, "Reminder e-mails",
 * "Licence activation by the operator" and "End of a licence"). Each is sent once per last day, because the last day is
 * part of its key; an extension therefore starts them again. This class never changes a business.
 */
@Component
public class LicenceReminders {

	private final JdbcClient jdbc;

	private final Outbox outbox;

	private final Texts texts;

	private final LicenceLinks links;

	private final PortalProperties properties;

	private final Clock clock;

	LicenceReminders(JdbcClient jdbc, Outbox outbox, Texts texts, LicenceLinks links, PortalProperties properties,
			Clock clock) {
		this.jdbc = jdbc;
		this.outbox = outbox;
		this.texts = texts;
		this.links = links;
		this.properties = properties;
		this.clock = clock;
	}

	@Scheduled(fixedDelayString = "PT1M")
	@Transactional
	public void send() {
		closeFulfilledRequests();
		LocalDate today = LocalDate.ofInstant(clock.instant(), properties.timeZone());
		for (Business b : jdbc.sql(Business.SELECT + "ORDER BY b.code").query(Business.class).list()) {
			if (b.trial()) {
				trial(b, today);
			}
			else {
				licence(b, today);
			}
		}
	}

	private void trial(Business b, LocalDate today) {
		if (!b.hasContact() || b.validUntil() == null) {
			return;
		}
		String link = links.link(b.code(), b.licenseLinkVersion(), b.lang());
		String lastDay = b.lang().format(b.validUntil());
		if (b.state().equals("trial-ended")) {
			toContact(b, "trial-ended", "trialEnded", b.code(), lastDay, link);
			return;
		}
		if (!b.state().equals("active")) {
			return; // suspended by the operator
		}
		// Ranges instead of single days, so a reminder is made up for if the server was off.
		long days = ChronoUnit.DAYS.between(today, b.validUntil());
		if (days >= 0 && days <= 1) {
			toContact(b, "trial-1", "trialReminder", b.code(), days, lastDay, link);
		}
		else if (days > 1 && days <= 7) {
			toContact(b, "trial-7", "trialReminder", b.code(), days, lastDay, link);
		}
	}

	private void licence(Business b, LocalDate today) {
		if (b.hasContact()) {
			toContact(b, "licensed", "licensed", b.code(), b.validUntil() == null
					? texts.get(b.lang(), "mail.licensed.unlimited")
					: texts.get(b.lang(), "mail.licensed.until", b.lang().format(b.validUntil())),
					properties.businessUrl(b.code()));
		}
		if (b.validUntil() == null) {
			return;
		}
		long days = ChronoUnit.DAYS.between(today, b.validUntil());
		if (days < 0) {
			toOperator(b, "licence-ended", "Licence ended: " + b.code(), "The licence of %s ended on %s.");
		}
		else if (days <= 7) {
			toOperator(b, "licence-7", "Licence ends soon: " + b.code(), "The licence of %s ends on %s.");
		}
		else if (days <= 30) {
			toOperator(b, "licence-30", "Licence ends soon: " + b.code(), "The licence of %s ends on %s.");
		}
	}

	private void toContact(Business b, String kind, String text, Object... args) {
		outbox.add(key(b, kind), b.registrationId(), b.email(),
				new Mail(texts.get(b.lang(), "mail." + text + ".subject", args),
						texts.get(b.lang(), "mail." + text + ".body", args)));
	}

	private void toOperator(Business b, String kind, String subject, String text) {
		outbox.add(key(b, kind), b.registrationId(), properties.operatorEmail(),
				new Mail(subject, text.formatted(b.code(), b.validUntil()) + """


						The business keeps working until you suspend it. On the server:
						./tenant.sh license %1$s <YYYY-MM-DD|unlimited>
						./tenant.sh suspend %1$s
						""".formatted(b.code())));
	}

	private static String key(Business b, String kind) {
		return kind + ":" + b.code() + ":" + (b.validUntil() == null ? "unlimited" : b.validUntil());
	}

	/** A request is done when a licence is active that differs from the plan at the time of the request. */
	private void closeFulfilledRequests() {
		jdbc.sql("""
				UPDATE licence_request q SET status = 'closed' FROM hosted_business b
				WHERE b.code = q.code AND q.status = 'open' AND b.plan = 'licensed'
				    AND (q.plan_before, q.valid_until_before) IS DISTINCT FROM (b.plan, b.valid_until)""").update();
	}

}
