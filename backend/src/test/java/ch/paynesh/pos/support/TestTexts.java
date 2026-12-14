package ch.paynesh.pos.support;

import java.nio.charset.StandardCharsets;

import org.springframework.context.support.ResourceBundleMessageSource;

import ch.paynesh.pos.common.Texts;
import ch.paynesh.pos.settings.Language;

/** The backend's message bundles, configured as in application.yml, for unit tests without a Spring context. */
public final class TestTexts {

	private TestTexts() {
	}

	public static ResourceBundleMessageSource messageSource() {
		var source = new ResourceBundleMessageSource();
		source.setBasename("i18n/messages");
		source.setDefaultEncoding(StandardCharsets.UTF_8.name());
		source.setFallbackToSystemLocale(false);
		source.setUseCodeAsDefaultMessage(false);
		source.setAlwaysUseMessageFormat(true);
		return source;
	}

	/** Texts whose current language is English. */
	public static Texts texts() {
		return texts(Language.EN);
	}

	public static Texts texts(Language current) {
		return new Texts(messageSource(), () -> current);
	}

}
