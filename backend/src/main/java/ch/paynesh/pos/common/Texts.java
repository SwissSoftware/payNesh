package ch.paynesh.pos.common;

import java.util.Locale;
import java.util.function.Supplier;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.MessageSource;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.settings.SettingsService;

/**
 * Texts of the message bundles {@code i18n/messages*.properties} (change add-multilanguage-support, design D3).
 * Renderers ask for a given language, error responses for the current business language. A missing key throws
 * {@link org.springframework.context.NoSuchMessageException}. Numeric arguments stay numbers so that choice formats work;
 * they are only small counts and limits. Amounts and dates are formatted by the caller and passed as text, so they keep
 * their Swiss format in every language (spec localization, "Formats stay the same in every language").
 */
@Component
public class Texts {

	private final MessageSource messages;

	private final Supplier<Language> current;

	@Autowired
	public Texts(MessageSource messages, SettingsService settings) {
		this(messages, settings::language);
	}

	/** Texts whose current language comes from {@code current}, e.g. for tests without a database. */
	public Texts(MessageSource messages, Supplier<Language> current) {
		this.messages = messages;
		this.current = current;
	}

	public String get(Language language, String key, Object... args) {
		return get(language.toLocale(), key, args);
	}

	/** The text in the current business language. */
	public String current(String key, Object... args) {
		return get(current.get(), key, args);
	}

	/** Resolves {@code text}, including arguments that are texts themselves. */
	public String get(Language language, ApiException.Text text) {
		return get(language, text.key(), text.args());
	}

	private String get(Locale locale, String key, Object... args) {
		Object[] plain = new Object[args.length];
		for (int i = 0; i < args.length; i++) {
			Object a = args[i];
			// Ids are longs; as text they keep their digits without grouping separators.
			plain[i] = a instanceof ApiException.Text t ? get(locale, t.key(), t.args())
					: a instanceof Long id ? String.valueOf(id) : a;
		}
		return messages.getMessage(key, plain, locale);
	}

}
