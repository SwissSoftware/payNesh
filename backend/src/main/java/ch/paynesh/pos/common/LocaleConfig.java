package ch.paynesh.pos.common;

import java.util.Locale;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.LocaleResolver;

import ch.paynesh.pos.settings.SettingsService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/**
 * Every request runs in the business language, whatever the client asks for (change add-multilanguage-support, design
 * D3), so Spring's bean-validation and problem messages come out in it too.
 */
@Configuration(proxyBeanMethods = false)
public class LocaleConfig {

	@Bean
	LocaleResolver localeResolver(SettingsService settings) {
		return new LocaleResolver() {

			@Override
			public Locale resolveLocale(HttpServletRequest request) {
				return settings.language().toLocale();
			}

			@Override
			public void setLocale(HttpServletRequest request, HttpServletResponse response, Locale locale) {
				throw new UnsupportedOperationException("The language is a business setting");
			}

		};
	}

}
