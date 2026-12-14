package ch.paynesh.pos.common;

import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.Map;

import org.springframework.http.HttpStatus;

/**
 * An error that maps directly to an RFC 9457 problem response. The detail and field errors are message keys with
 * arguments, resolved in the business language by {@link ApiExceptionHandler} (change add-multilanguage-support,
 * design D3).
 */
public class ApiException extends RuntimeException {

	/** A message key with its arguments; an argument may itself be a {@code Text}, resolved first. */
	public record Text(String key, Object... args) {

		@Override
		public String toString() {
			return args.length == 0 ? key : key + Arrays.toString(args);
		}

	}

	private final HttpStatus status;

	private final Text detail;

	private final Map<String, Text> fieldErrors = new LinkedHashMap<>();

	private final Map<String, Object> properties = new LinkedHashMap<>();

	private ApiException(HttpStatus status, Text detail) {
		super(detail.toString());
		this.status = status;
		this.detail = detail;
	}

	/** An error whose detail is the message {@code key} with {@code args}. */
	public static ApiException of(HttpStatus status, String key, Object... args) {
		return new ApiException(status, new Text(key, args));
	}

	/** 400 "Validation failed" with the given field errors (field to message key). */
	public static ApiException validation(Map<String, Text> fieldErrors) {
		var ex = new ApiException(HttpStatus.BAD_REQUEST, new Text("error.validationFailed"));
		ex.fieldErrors.putAll(fieldErrors);
		return ex;
	}

	/** 400 "Validation failed" with one field error. */
	public static ApiException validation(String field, String key, Object... args) {
		return validation(Map.of(field, new Text(key, args)));
	}

	/** 404 for {@code what}, e.g. {@code order}: the message key {@code error.notFound.order}. */
	public static ApiException notFound(String what) {
		return of(HttpStatus.NOT_FOUND, "error.notFound." + what);
	}

	public static ApiException conflict(String key, Object... args) {
		return of(HttpStatus.CONFLICT, key, args);
	}

	/** Adds a field error to the problem response. */
	public ApiException field(String field, String key, Object... args) {
		fieldErrors.put(field, new Text(key, args));
		return this;
	}

	/** Adds an extra member to the problem response, e.g. the names of blocking items. */
	public ApiException with(String name, Object value) {
		properties.put(name, value);
		return this;
	}

	public Map<String, Object> properties() {
		return properties;
	}

	public HttpStatus status() {
		return status;
	}

	public Text detail() {
		return detail;
	}

	public Map<String, Text> fieldErrors() {
		return fieldErrors;
	}

}
