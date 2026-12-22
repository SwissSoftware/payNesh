package ch.paynesh.pos.common;

import java.util.LinkedHashMap;
import java.util.Map;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.AuthenticationException;
import org.springframework.web.ErrorResponse;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.context.request.WebRequest;
import org.springframework.web.servlet.mvc.method.annotation.ResponseEntityExceptionHandler;

import ch.paynesh.pos.business.BusinessProblems;
import ch.paynesh.pos.business.CurrentBusiness;
import ch.paynesh.pos.business.BusinessUnavailableException;
import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.settings.SettingsService;

/**
 * Turns errors into RFC 9457 problem responses. Validation errors carry an {@code errors} map of field to message.
 */
@RestControllerAdvice
public class ApiExceptionHandler extends ResponseEntityExceptionHandler {

	private static final Logger log = LoggerFactory.getLogger(ApiExceptionHandler.class);

	private final Texts texts;

	private final SettingsService settings;

	private final CurrentBusiness current;

	public ApiExceptionHandler(Texts texts, SettingsService settings, CurrentBusiness current) {
		this.texts = texts;
		this.settings = settings;
		this.current = current;
	}

	/**
	 * Resolves the detail and field errors in the business language (change add-multilanguage-support, D3); on the
	 * guest endpoints in the language of the guest page (change self-ordering, spec localization, "Messages to guests
	 * in the guest's language").
	 */
	@ExceptionHandler(ApiException.class)
	ResponseEntity<ProblemDetail> handleApiException(ApiException ex, jakarta.servlet.http.HttpServletRequest request) {
		Language language = ch.paynesh.pos.guest.GuestLanguage.of(request).orElseGet(settings::language);
		ProblemDetail problem = ProblemDetail.forStatusAndDetail(ex.status(), texts.get(language, ex.detail()));
		if (!ex.fieldErrors().isEmpty()) {
			Map<String, String> errors = new LinkedHashMap<>();
			ex.fieldErrors().forEach((field, text) -> errors.put(field, texts.get(language, text)));
			problem.setProperty("errors", errors);
		}
		ex.properties().forEach(problem::setProperty);
		return ResponseEntity.status(ex.status()).body(problem);
	}

	/**
	 * Last resort for unexpected errors (spec staff-access, "Server errors keep the session"): logs the exception and
	 * answers 500 with a generic detail, so no SQL or class names reach the client. Security exceptions are rethrown so
	 * Spring Security still answers 401/403, and exceptions that carry their own status keep it.
	 */
	@ExceptionHandler(Exception.class)
	ResponseEntity<Object> handleUnexpected(Exception ex, WebRequest request) throws Exception {
		if (ex instanceof AccessDeniedException || ex instanceof AuthenticationException) {
			throw ex;
		}
		// The business's database stopped accepting connections or ended the one in use (change share-hosted-backend,
		// design D4). Checked first: the generic answer below reads the business language from that database.
		if (current.multiBusiness() ? BusinessUnavailableException.databaseGone(ex)
				: BusinessUnavailableException.causedBy(ex)) {
			current.connectionLost();
			return BusinessProblems.notAvailable();
		}
		if (ex instanceof ErrorResponse errorResponse) {
			return ResponseEntity.status(errorResponse.getStatusCode())
				.headers(errorResponse.getHeaders())
				.body(errorResponse.getBody());
		}
		log.error("Unexpected error on {}", request.getDescription(false), ex);
		ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.INTERNAL_SERVER_ERROR,
				texts.current("error.unexpected"));
		return ResponseEntity.internalServerError().body(problem);
	}

	@Override
	protected ResponseEntity<Object> handleMaxUploadSizeExceededException(MaxUploadSizeExceededException ex,
			HttpHeaders headers, HttpStatusCode status, WebRequest request) {
		ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.CONTENT_TOO_LARGE,
				texts.current("error.image.tooLarge"));
		return ResponseEntity.status(HttpStatus.CONTENT_TOO_LARGE).body(problem);
	}

	@Override
	protected ResponseEntity<Object> handleMethodArgumentNotValid(MethodArgumentNotValidException ex,
			HttpHeaders headers, HttpStatusCode status, WebRequest request) {
		Map<String, String> errors = new LinkedHashMap<>();
		ex.getBindingResult().getFieldErrors().forEach(e -> errors.putIfAbsent(e.getField(), e.getDefaultMessage()));
		ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST,
				texts.current("error.validationFailed"));
		problem.setProperty("errors", errors);
		return ResponseEntity.badRequest().body(problem);
	}

}
