package ch.paynesh.portal.licence;

import java.sql.Date;
import java.sql.Timestamp;
import java.time.Clock;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import ch.paynesh.portal.PortalProperties;
import ch.paynesh.portal.common.Inputs;
import ch.paynesh.portal.common.Language;
import ch.paynesh.portal.common.Texts;
import ch.paynesh.portal.common.Tokens;
import ch.paynesh.portal.mail.Mail;
import ch.paynesh.portal.mail.Outbox;

/** Licence requests (spec trial-licensing, "Licence request" and "Access to the licence request"). */
@Service
public class LicenceService {

	private final JdbcClient jdbc;

	private final LicenceLinks links;

	private final Outbox outbox;

	private final Texts texts;

	private final PortalProperties properties;

	private final Clock clock;

	LicenceService(JdbcClient jdbc, LicenceLinks links, Outbox outbox, Texts texts, PortalProperties properties,
			Clock clock) {
		this.jdbc = jdbc;
		this.links = links;
		this.outbox = outbox;
		this.texts = texts;
		this.properties = properties;
		this.clock = clock;
	}

	/** What the page asks for. */
	public record Form(String billingName, String billingAddress, String contact, String message) {
	}

	/** The business a personal link belongs to. */
	Optional<Business> byLink(String code, String token) {
		return find(code).filter(b -> Tokens.equal(links.token(b.code(), b.licenseLinkVersion()), token));
	}

	private Optional<Business> find(String code) {
		return jdbc.sql(Business.SELECT + "WHERE b.code = ?").param(code).query(Business.class).optional();
	}

	Optional<Form> openRequest(String code) {
		return jdbc.sql("""
				SELECT billing_name, billing_address, contact, message FROM licence_request
				WHERE code = ? AND status = 'open'""").param(code).query(Form.class).optional();
	}

	static Form check(Form in, Map<String, Inputs.Error> errors) {
		return new Form(Inputs.text(in.billingName(), "billingName", 120, true, errors),
				Inputs.text(in.billingAddress(), "billingAddress", 300, true, errors),
				Inputs.text(in.contact(), "contact", 200, true, errors),
				Inputs.text(in.message(), "message", 1000, false, errors));
	}

	/** Stores the request or updates the open one, tells the operator and confirms the receipt to the contact. */
	@Transactional
	public void request(Business business, Form form, Language language) {
		Timestamp now = Timestamp.from(clock.instant());
		String request = jdbc.sql("""
				INSERT INTO licence_request (code, billing_name, billing_address, contact, message, language,
				    plan_before, valid_until_before, created_at, updated_at)
				VALUES (?, ?, ?, ?, NULLIF(?, ''), ?, ?, ?, ?, ?)
				ON CONFLICT (code) WHERE status = 'open' DO UPDATE SET billing_name = excluded.billing_name,
				    billing_address = excluded.billing_address, contact = excluded.contact, message = excluded.message,
				    language = excluded.language, updated_at = excluded.updated_at, updates = licence_request.updates + 1
				RETURNING id || ':' || updates""")
			.params(business.code(), form.billingName(), form.billingAddress(), form.contact(), form.message(),
					language.code(), business.plan(),
					business.validUntil() == null ? null : Date.valueOf(business.validUntil()), now, now)
			.query(String.class)
			.single();
		outbox.add("licence-request:" + request, business.registrationId(), properties.operatorEmail(),
				new Mail("Licence request: " + business.code(), """
						%s licence request for %s

						Plan: %s, last day: %s, state: %s

						Billing name: %s
						Billing address:
						%s

						Contact: %s
						Message: %s

						After the invoice, activate the licence on the server:
						./tenant.sh license %s <YYYY-MM-DD|unlimited>
						""".formatted(request.endsWith(":0") ? "New" : "Changed", business.code(), business.plan(),
						business.validUntil() == null ? "-" : business.validUntil(), business.state(),
						form.billingName(), form.billingAddress(), form.contact(),
						form.message().isEmpty() ? "-" : form.message(), business.code())));
		if (business.hasContact()) {
			outbox.add("licence-received:" + request, business.registrationId(), business.email(),
					mail(language, "licenceReceived", business.code()));
		}
	}

	/** Sends the link again if code and address belong together; the caller cannot tell whether they do. */
	@Transactional
	public void sendLink(String code, String email) {
		Instant now = clock.instant();
		find(code).filter(b -> b.hasContact() && b.email().equals(email))
			.ifPresent(b -> outbox.add("licence-link:" + code + ":" + now.toEpochMilli(), b.registrationId(), b.email(),
					mail(b.lang(), "licenceLink", code, links.link(code, b.licenseLinkVersion(), b.lang()))));
	}

	private Mail mail(Language language, String kind, Object... args) {
		return new Mail(texts.get(language, "mail." + kind + ".subject", args),
				texts.get(language, "mail." + kind + ".body", args));
	}

}
