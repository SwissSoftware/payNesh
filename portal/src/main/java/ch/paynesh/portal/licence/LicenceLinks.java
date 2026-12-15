package ch.paynesh.portal.licence;

import org.springframework.stereotype.Component;

import ch.paynesh.portal.PortalProperties;
import ch.paynesh.portal.common.Language;
import ch.paynesh.portal.common.Tokens;

/**
 * Personal links of the licence page (design D3): HMAC of code and version with the server's secret, so each e-mail can
 * contain the same link without storing it. {@code signup.sh} computes the same link for the app.
 */
@Component
public class LicenceLinks {

	private final PortalProperties properties;

	LicenceLinks(PortalProperties properties) {
		this.properties = properties;
		if (properties.secret() == null || properties.secret().length() < 32) {
			throw new IllegalStateException("POS_SIGNUP_SECRET must have at least 32 characters");
		}
	}

	public String link(String code, int version, Language language) {
		return properties.url("/licence?b=" + code + "&t=" + token(code, version) + "&lang=" + language.code());
	}

	String token(String code, int version) {
		return Tokens.hmac(properties.secret(), code + ":" + version);
	}

}
