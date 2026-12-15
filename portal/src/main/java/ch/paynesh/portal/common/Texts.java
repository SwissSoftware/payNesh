package ch.paynesh.portal.common;

import org.springframework.context.MessageSource;
import org.springframework.stereotype.Component;

/** Texts of {@code i18n/messages*.properties}. A missing key is an error. */
@Component
public class Texts {

	private final MessageSource messages;

	public Texts(MessageSource messages) {
		this.messages = messages;
	}

	public String get(Language language, String key, Object... args) {
		return messages.getMessage(key, args, language.locale());
	}

}
