package ch.paynesh.portal.registration;

import java.sql.Timestamp;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Optional;
import java.util.regex.Pattern;

import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

import ch.paynesh.portal.PortalProperties;
import ch.paynesh.portal.common.Inputs;
import ch.paynesh.portal.common.Language;
import ch.paynesh.portal.common.Texts;
import ch.paynesh.portal.common.Tokens;
import ch.paynesh.portal.mail.Mail;
import ch.paynesh.portal.mail.Outbox;

/** Registrations up to their confirmation, and their deletion (spec self-registration; design D3). */
@Service
public class RegistrationService {

	static final Duration LINK_VALID = Duration.ofHours(48);

	static final Duration UNCONFIRMED_KEPT = Duration.ofDays(7);

	/** No dots or slashes: the name must not look like a web address in an e-mail. */
	private static final Pattern CONTACT_NAME = Pattern.compile("[\\p{L}\\p{M} '’-]*\\p{L}[\\p{L}\\p{M} '’-]*");

	private static final Pattern PHONE = Pattern.compile("\\+?[0-9 ()/.-]{6,30}");

	private final JdbcClient jdbc;

	private final TransactionTemplate transaction;

	private final BusinessCodes codes;

	private final PinHasher pins;

	private final Outbox outbox;

	private final Texts texts;

	private final PortalProperties properties;

	private final Clock clock;

	RegistrationService(JdbcClient jdbc, TransactionTemplate transaction, BusinessCodes codes, PinHasher pins,
			Outbox outbox, Texts texts, PortalProperties properties, Clock clock) {
		this.jdbc = jdbc;
		this.transaction = transaction;
		this.codes = codes;
		this.pins = pins;
		this.outbox = outbox;
		this.texts = texts;
		this.properties = properties;
		this.clock = clock;
	}

	/** The form as typed. */
	public record Form(String businessName, String code, String contactName, String email, String phone,
			String language, boolean accept) {
	}

	/** Checked input, or the errors per field. */
	record Checked(Form form, Map<String, Inputs.Error> errors) {
	}

	Checked check(Form in) {
		expireOverdue();
		Map<String, Inputs.Error> errors = new LinkedHashMap<>();
		String name = Inputs.clean(in.businessName());
		if (name.isEmpty()) {
			errors.put("businessName", new Inputs.Error("error.required"));
		}
		else if (!BusinessCodes.validName(name)) {
			errors.put("businessName", new Inputs.Error("error.businessName"));
		}
		String code = Inputs.clean(in.code());
		if (code.isEmpty()) {
			// Without the script of the page, the suggestion appears here.
			code = codes.suggest(name);
			errors.put("code", new Inputs.Error("error.required"));
		}
		else if (!BusinessCodes.validCode(code)) {
			errors.put("code", new Inputs.Error("error.code.invalid"));
		}
		else if (!codes.available(code)) {
			errors.put("code", new Inputs.Error("error.code.taken"));
		}
		String contact = Inputs.text(in.contactName(), "contactName", 80, true, errors);
		if (!errors.containsKey("contactName") && !CONTACT_NAME.matcher(contact).matches()) {
			errors.put("contactName", new Inputs.Error("error.contactName"));
		}
		String email = Inputs.email(in.email(), "email", errors);
		String phone = Inputs.clean(in.phone());
		if (!phone.isEmpty() && !PHONE.matcher(phone).matches()) {
			errors.put("phone", new Inputs.Error("error.phone"));
		}
		if (Language.parseOrNull(in.language()) == null) {
			errors.put("language", new Inputs.Error("error.required"));
		}
		if (!in.accept()) {
			errors.put("accept", new Inputs.Error("error.accept"));
		}
		return new Checked(new Form(name, code, contact, email, phone, in.language(), in.accept()), errors);
	}

	/**
	 * Stores a checked form and sends the confirmation link. An address that already has a business gets an e-mail
	 * naming it instead; the caller cannot tell the difference (spec "One trial per e-mail address"). An earlier
	 * registration of the address that was never confirmed is replaced.
	 * @return false if someone else took the code in the meantime
	 */
	boolean submit(Form form) {
		try {
			transaction.executeWithoutResult(tx -> store(form));
			return true;
		}
		catch (DuplicateKeyException ex) {
			return false;
		}
	}

	private void store(Form form) {
		Instant now = clock.instant();
		jdbc.sql("DELETE FROM registration WHERE email = ? AND status = 'submitted'").param(form.email()).update();
		Optional<Registration> known = jdbc
			.sql("SELECT " + Registration.COLUMNS + " FROM registration WHERE email = ? AND status <> 'expired'")
			.param(form.email())
			.query(Registration.class)
			.optional();
		if (known.isPresent()) {
			Registration r = known.get();
			// At most one such e-mail per day, so nobody can fill a mailbox with them.
			outbox.add("known:" + r.id() + ":" + LocalDate.ofInstant(now, properties.timeZone()), r.id(), r.email(),
					mail(r.lang(), "known", r.code(), properties.businessUrl(r.code())));
			return;
		}
		String token = Tokens.random();
		Timestamp at = Timestamp.from(now);
		long id = jdbc.sql("""
				INSERT INTO registration (code, business_name, contact_name, email, phone, language, terms_version,
				    terms_accepted_at, token_hash, submitted_at)
				VALUES (?, ?, ?, ?, NULLIF(?, ''), ?, ?, ?, ?, ?) RETURNING id""")
			.params(form.code(), form.businessName(), form.contactName(), form.email(), form.phone(), form.language(),
					properties.termsVersion(), at, Tokens.sha256(token), at)
			.query(Long.class)
			.single();
		// Only the code is repeated: this e-mail may reach someone who did not register.
		outbox.add("confirm:" + id, id, form.email(), mail(Language.parseOrNull(form.language()), "confirm", form.code(),
				properties.url("/confirm?t=" + token + "&lang=" + form.language())));
	}

	private Mail mail(Language language, String kind, Object... args) {
		return new Mail(texts.get(language, "mail." + kind + ".subject", args),
				texts.get(language, "mail." + kind + ".body", args));
	}

	Optional<Registration> byToken(String token) {
		expireOverdue();
		return jdbc.sql("SELECT " + Registration.COLUMNS + " FROM registration WHERE token_hash = ?")
			.param(Tokens.sha256(token))
			.query(Registration.class)
			.optional();
	}

	/** Confirms once; a registration that is not waiting for its confirmation stays as it is. */
	void confirm(Registration registration, String pin) {
		jdbc.sql("""
				UPDATE registration SET status = 'confirmed', confirmed_at = ?, pin_hash = ?
				WHERE id = ? AND status = 'submitted'""")
			.params(Timestamp.from(clock.instant()), pins.hash(pin), registration.id())
			.update();
	}

	/** Releases the codes of registrations whose link is no longer valid. */
	void expireOverdue() {
		jdbc.sql("UPDATE registration SET status = 'expired' WHERE status = 'submitted' AND submitted_at <= ?")
			.param(Timestamp.from(clock.instant().minus(LINK_VALID)))
			.update();
	}

	/** Spec "Retention of registration data"; e-mails that could not be sent go too. */
	@Scheduled(fixedDelayString = "PT1H")
	public void deleteOld() {
		expireOverdue();
		Timestamp before = Timestamp.from(clock.instant().minus(UNCONFIRMED_KEPT));
		jdbc.sql("DELETE FROM registration WHERE status = 'expired' AND submitted_at <= ?").param(before).update();
		jdbc.sql("UPDATE outbox SET recipient = NULL, subject = NULL, body = NULL WHERE given_up_at <= ?")
			.param(before)
			.update();
	}

}
