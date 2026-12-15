package ch.paynesh.portal.common;

import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.time.format.FormatStyle;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;

/** The supported languages, with the codes backend/ uses. */
public enum Language {

	DE("Deutsch"), FR("Français"), IT("Italiano"), EN("English"), ES("Español");

	private final String label;

	Language(String label) {
		this.label = label;
	}

	public String code() {
		return name().toLowerCase(Locale.ROOT);
	}

	/** The language's own name, for the language switch. */
	public String label() {
		return label;
	}

	public Locale locale() {
		return Locale.of(code());
	}

	public String format(LocalDate date) {
		return date.format(DateTimeFormatter.ofLocalizedDate(FormatStyle.LONG).withLocale(locale()));
	}

	/** The language with this code, or null. */
	public static Language parseOrNull(String code) {
		return Arrays.stream(values()).filter(l -> l.code().equals(code)).findFirst().orElse(null);
	}

	/** The language of a page whose locale {@link PageLocaleResolver} has chosen. */
	public static Language of(Locale locale) {
		Language language = parseOrNull(locale.getLanguage());
		return language == null ? EN : language;
	}

	static List<Locale> locales() {
		return Arrays.stream(values()).map(Language::locale).toList();
	}

}
