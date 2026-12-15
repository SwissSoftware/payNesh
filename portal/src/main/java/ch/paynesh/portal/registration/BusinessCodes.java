package ch.paynesh.portal.registration;

import java.text.Normalizer;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.regex.Pattern;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Component;

import ch.paynesh.portal.PortalProperties;

/** Rules for business names and codes (spec self-registration, "Choice of the business code"; design D3, D7). */
@Component
public class BusinessCodes {

	private static final List<String> RESERVED = List.of("www", "api", "app", "admin", "mail", "smtp", "imap", "ftp",
			"ns1", "ns2", "status", "support", "help", "portal", "register", "licence", "license", "test", "demo",
			"paynesh");

	/** As in tenant.sh, which checks again; a host name may also not end with a hyphen. */
	private static final Pattern CODE = Pattern.compile("[a-z][a-z0-9-]{1,28}[a-z0-9]");

	/** As in tenant.sh: the name ends up in an env file, where other characters have a meaning. */
	private static final Pattern NAME = Pattern.compile("[\\p{L}\\p{M}\\p{Nd} &'.,\\-()/+!]{1,80}");

	private static final Pattern LETTER_OR_DIGIT = Pattern.compile("[\\p{L}\\p{Nd}]");

	private final JdbcClient jdbc;

	private final Set<String> reserved;

	BusinessCodes(JdbcClient jdbc, PortalProperties properties) {
		this.jdbc = jdbc;
		this.reserved = new HashSet<>(RESERVED);
		if (properties.reservedCodes() != null) {
			properties.reservedCodes().forEach(code -> reserved.add(code.strip().toLowerCase(Locale.ROOT)));
		}
	}

	static boolean validName(String name) {
		return NAME.matcher(name).matches() && LETTER_OR_DIGIT.matcher(name).find();
	}

	static boolean validCode(String code) {
		return CODE.matcher(code).matches();
	}

	/** Not reserved, never used on this server, and not reserved by an open registration. */
	boolean available(String code) {
		return !reserved.contains(code) && jdbc.sql("""
				SELECT NOT EXISTS (SELECT 1 FROM known_code WHERE code = :code)
				   AND NOT EXISTS (SELECT 1 FROM registration WHERE code = :code AND status <> 'expired')""")
			.param("code", code)
			.query(Boolean.class)
			.single();
	}

	/** An available code made from the name, e.g. {@code restaurant-baeren}, or an empty string. */
	String suggest(String name) {
		String base = fromName(name, 30);
		if (!validCode(base) || available(base)) {
			return validCode(base) ? base : "";
		}
		for (int i = 2; i < 10; i++) {
			String numbered = fromName(name, 28) + "-" + i;
			if (available(numbered)) {
				return numbered;
			}
		}
		return "";
	}

	static String fromName(String name, int max) {
		String ascii = name.toLowerCase(Locale.ROOT)
			.replace("ä", "ae")
			.replace("ö", "oe")
			.replace("ü", "ue")
			.replace("ß", "ss")
			.replace("æ", "ae")
			.replace("œ", "oe")
			.replace("ø", "o");
		String code = Normalizer.normalize(ascii, Normalizer.Form.NFD)
			.replaceAll("[\\p{M}'’]", "")
			.replaceAll("[^a-z0-9]+", "-")
			.replaceAll("^[^a-z]+", "");
		return code.substring(0, Math.min(max, code.length())).replaceAll("-+$", "");
	}

}
