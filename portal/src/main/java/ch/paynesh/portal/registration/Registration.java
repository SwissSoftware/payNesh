package ch.paynesh.portal.registration;

import ch.paynesh.portal.common.Language;

public record Registration(long id, String code, String businessName, String contactName, String email, String phone,
		String language, String status, int failures, String failureReason) {

	static final String COLUMNS = """
			id, code, business_name, contact_name, email, phone, language, status, failures, failure_reason""";

	public Language lang() {
		return Language.parseOrNull(language);
	}

}
