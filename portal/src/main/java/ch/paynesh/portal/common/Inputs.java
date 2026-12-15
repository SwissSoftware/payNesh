package ch.paynesh.portal.common;

import java.text.Normalizer;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Pattern;

/** Checks of typed values. Errors are collected per field as message key and arguments. */
public final class Inputs {

	/** A message key with its arguments. */
	public record Error(String key, Object... args) {
	}

	private static final Pattern EMAIL = Pattern
		.compile("[a-z0-9.!#$%&'*+/=?^_`{|}~-]{1,64}@[a-z0-9]([a-z0-9-]*[a-z0-9])?(\\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+");

	private Inputs() {
	}

	/** Trimmed and composed (so "ä" is one character), or an empty string. */
	public static String clean(String value) {
		return value == null ? "" : Normalizer.normalize(value, Normalizer.Form.NFC).strip();
	}

	/** The cleaned value; reports a missing one if required, and one that is too long. */
	public static String text(String value, String field, int max, boolean required, Map<String, Error> errors) {
		String v = clean(value);
		if (v.isEmpty() && required) {
			errors.put(field, new Error("error.required"));
		}
		else if (v.length() > max) {
			errors.put(field, new Error("error.maxLength", max));
		}
		return v;
	}

	public static String email(String value, String field, Map<String, Error> errors) {
		String v = text(value, field, 254, true, errors).toLowerCase(Locale.ROOT);
		if (!errors.containsKey(field) && !EMAIL.matcher(v).matches()) {
			errors.put(field, new Error("error.email"));
		}
		return v;
	}

}
