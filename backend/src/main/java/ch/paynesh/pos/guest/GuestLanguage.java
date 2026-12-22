package ch.paynesh.pos.guest;

import java.util.Optional;

import ch.paynesh.pos.settings.Language;
import jakarta.servlet.http.HttpServletRequest;

/**
 * The language the guest page currently uses, sent as {@code Accept-Language} on {@code /guest/**} (spec localization,
 * "Messages to guests in the guest's language"). Staff requests always use the business language.
 */
public final class GuestLanguage {

	private GuestLanguage() {
	}

	public static Optional<Language> of(HttpServletRequest request) {
		if (request == null) {
			return Optional.empty();
		}
		String path = request.getRequestURI().substring(request.getContextPath().length());
		String header = request.getHeader("Accept-Language");
		if (!path.startsWith("/guest/") || header == null || header.length() < 2) {
			return Optional.empty();
		}
		return Optional.ofNullable(Language.parseOrNull(header.substring(0, 2).toLowerCase()));
	}

}
