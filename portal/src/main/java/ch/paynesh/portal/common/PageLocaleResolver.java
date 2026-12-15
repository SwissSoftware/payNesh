package ch.paynesh.portal.common;

import java.util.Locale;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.LocaleResolver;
import org.springframework.web.servlet.i18n.AcceptHeaderLocaleResolver;

import jakarta.servlet.http.HttpServletRequest;

/**
 * Language of a page: the {@code lang} parameter, which every link, form and e-mail carries, then the browser's
 * language, then English (spec self-registration, "Language of the registration"). No cookie is needed.
 */
class PageLocaleResolver extends AcceptHeaderLocaleResolver {

	PageLocaleResolver() {
		setSupportedLocales(Language.locales());
		setDefaultLocale(Language.EN.locale());
	}

	@Override
	public Locale resolveLocale(HttpServletRequest request) {
		Language chosen = Language.parseOrNull(request.getParameter("lang"));
		return chosen != null ? chosen.locale() : super.resolveLocale(request);
	}

	@Configuration
	static class Config {

		@Bean
		LocaleResolver localeResolver() {
			return new PageLocaleResolver();
		}

	}

}
