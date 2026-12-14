package ch.paynesh.pos.settings;

import java.util.Locale;

import com.fasterxml.jackson.annotation.JsonCreator;
import com.fasterxml.jackson.annotation.JsonValue;

/**
 * The business language (spec localization, "Supported languages"; change add-multilanguage-support, design D1). It
 * decides the language of the app, the server's messages, and every document the system produces.
 */
public enum Language {

	EN, DE, FR, IT, ES;

	/** The code used in the API and the database, e.g. {@code fr}. */
	@JsonValue
	public String code() {
		return name().toLowerCase(Locale.ROOT);
	}

	public Locale toLocale() {
		return Locale.of(code());
	}

	/** Parses a supported code such as {@code fr}; anything else throws {@link IllegalArgumentException}. */
	@JsonCreator
	public static Language fromCode(String code) {
		if (code != null) {
			for (Language l : values()) {
				if (l.code().equals(code)) {
					return l;
				}
			}
		}
		throw new IllegalArgumentException("Unsupported language: " + code);
	}

	/** Like {@link #fromCode} but returns null for an unsupported code. */
	public static Language parseOrNull(String code) {
		try {
			return fromCode(code);
		}
		catch (IllegalArgumentException ex) {
			return null;
		}
	}

}
