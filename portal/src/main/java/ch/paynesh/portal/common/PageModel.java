package ch.paynesh.portal.common;

import java.util.List;
import java.util.Locale;

import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.bind.annotation.ModelAttribute;

import ch.paynesh.portal.PortalProperties;

/** Values every page uses. */
@ControllerAdvice
class PageModel {

	private final PortalProperties properties;

	PageModel(PortalProperties properties) {
		this.properties = properties;
	}

	@ModelAttribute("language")
	Language language(Locale locale) {
		return Language.of(locale);
	}

	@ModelAttribute("languages")
	List<Language> languages() {
		return List.of(Language.values());
	}

	@ModelAttribute("settings")
	PortalProperties settings() {
		return properties;
	}

}
