package ch.paynesh.pos.business;

import java.io.IOException;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;

import jakarta.servlet.http.HttpServletResponse;

/**
 * The "not available" answer of a business, with the same body as the Caddy page of a suspended business (change
 * share-hosted-backend, design D2). Fixed text: there is no business, so no business language either.
 */
public final class BusinessProblems {

	/** Byte for byte the body that {@code tenant.sh generate} writes for a suspended business. */
	public static final String NOT_AVAILABLE_BODY = "{\"status\":503,\"title\":\"Service Unavailable\",\"detail\":\"This installation is not available\"}";

	static final String NOT_FOUND_BODY = "{\"status\":404,\"title\":\"Not Found\"}";

	private BusinessProblems() {
	}

	public static void writeNotAvailable(HttpServletResponse response) throws IOException {
		write(response, HttpStatus.SERVICE_UNAVAILABLE, NOT_AVAILABLE_BODY);
	}

	public static ResponseEntity<Object> notAvailable() {
		return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
			.contentType(MediaType.APPLICATION_PROBLEM_JSON)
			.body(NOT_AVAILABLE_BODY);
	}

	static void write(HttpServletResponse response, HttpStatus status, String body) throws IOException {
		response.setStatus(status.value());
		response.setContentType(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
		response.setCharacterEncoding("UTF-8");
		response.getWriter().write(body);
	}

}
