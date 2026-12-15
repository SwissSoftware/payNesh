package ch.paynesh.portal;

import java.time.ZoneId;
import java.util.List;

import org.springframework.boot.context.properties.ConfigurationProperties;

/** Settings from deploy/cloud/.env; {@code signup.sh setup} checks that the required ones are set. */
@ConfigurationProperties("portal")
public record PortalProperties(String domain, String secret, String operatorEmail, String mailFrom, String termsUrl,
		String privacyUrl, String termsVersion, String pricingUrl, int trialDays, List<String> reservedCodes,
		ZoneId timeZone) {

	/** An address on the hosting domain, e.g. {@code url("/register")}. */
	public String url(String path) {
		return "https://" + domain + path;
	}

	public String businessUrl(String code) {
		return "https://" + code + "." + domain + "/";
	}

}
