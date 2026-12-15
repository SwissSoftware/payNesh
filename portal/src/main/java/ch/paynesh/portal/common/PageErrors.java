package ch.paynesh.portal.common;

import java.util.Locale;
import java.util.Map;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.ui.Model;
import org.springframework.web.ErrorResponse;
import org.springframework.web.bind.annotation.ControllerAdvice;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.servlet.ModelAndView;
import org.springframework.web.servlet.resource.NoResourceFoundException;

/** Error pages in the visitor's language. */
@ControllerAdvice
public class PageErrors {

	private static final Logger log = LoggerFactory.getLogger(PageErrors.class);

	/** The link in a request belongs to nothing. */
	public static class NotFound extends RuntimeException {

		private static final long serialVersionUID = 1L;

	}

	@ExceptionHandler({ NotFound.class, NoResourceFoundException.class })
	ModelAndView notFound(Locale locale) {
		return page("notFound", HttpStatus.NOT_FOUND, locale);
	}

	@ExceptionHandler
	ModelAndView failure(Exception ex, Locale locale) {
		// Wrong methods and parameters keep their status; only real failures are logged.
		HttpStatusCode status = ex instanceof ErrorResponse response ? response.getStatusCode()
				: HttpStatus.INTERNAL_SERVER_ERROR;
		if (status.is5xxServerError()) {
			log.error("Request failed", ex);
		}
		return page("failure", status, locale);
	}

	/** The attributes of {@link PageModel} are not set when an exception is handled. */
	private static ModelAndView page(String page, HttpStatusCode status, Locale locale) {
		return new ModelAndView("message", Map.of("page", page, "language", Language.of(locale)), status);
	}

	/** Shows {@code <page>.title} and {@code <page>.text}. */
	public static String message(Model model, String page, Object... args) {
		model.addAttribute("page", page);
		model.addAttribute("args", args);
		return "message";
	}

}
