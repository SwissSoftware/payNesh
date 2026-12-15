package ch.paynesh.portal.licence;

import java.time.LocalDate;

import ch.paynesh.portal.common.Language;

/**
 * A hosted business as mirrored by {@code signup.sh}, with the contact from its registration. Businesses the operator
 * created by hand have no contact.
 */
public record Business(String code, String plan, LocalDate validUntil, String state, int licenseLinkVersion,
		Long registrationId, String businessName, String contactName, String email, String phone, String language) {

	static final String SELECT = """
			SELECT b.code, b.plan, b.valid_until, b.state, b.license_link_version, r.id AS registration_id,
			    r.business_name, r.contact_name, r.email, r.phone, r.language
			FROM hosted_business b LEFT JOIN registration r ON r.code = b.code AND r.status = 'ready' """;

	boolean trial() {
		return plan.equals("trial");
	}

	boolean hasContact() {
		return registrationId != null;
	}

	Language lang() {
		Language l = Language.parseOrNull(language);
		return l == null ? Language.EN : l;
	}

}
