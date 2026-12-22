package ch.paynesh.pos.business;

import java.io.IOException;

import org.springframework.http.HttpStatus;
import org.springframework.web.filter.OncePerRequestFilter;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/**
 * Keeps {@code /internal/**} on the management port and everything else off it (change share-hosted-backend, design
 * D3). No network exposes the management port; tenant.sh reaches it inside the container. On the API port, which Caddy
 * forwards to, {@code /internal/**} does not exist.
 */
class ManagementPortFilter extends OncePerRequestFilter {

	private static final String INTERNAL = "/internal/";

	private final int managementPort;

	ManagementPortFilter(int managementPort) {
		this.managementPort = managementPort;
	}

	static String path(HttpServletRequest request) {
		return request.getRequestURI().substring(request.getContextPath().length());
	}

	static boolean internalPath(HttpServletRequest request) {
		return path(request).startsWith(INTERNAL);
	}

	@Override
	protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
			throws ServletException, IOException {
		boolean onManagementPort = managementPort > 0 && request.getLocalPort() == managementPort;
		if (internalPath(request) != onManagementPort) {
			BusinessProblems.write(response, HttpStatus.NOT_FOUND, BusinessProblems.NOT_FOUND_BODY);
			return;
		}
		chain.doFilter(request, response);
	}

}
