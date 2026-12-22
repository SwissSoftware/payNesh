package ch.paynesh.pos.business;

import java.io.IOException;

import org.springframework.web.filter.OncePerRequestFilter;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/**
 * Binds the business of a request on a shared hosted backend (change share-hosted-backend, design D1, D2). Runs before
 * authentication. Caddy sets {@code X-Pos-Business} from the subdomain and replaces any value the client sent; the
 * backend is reachable only from Caddy. A request without a code, or for a business that is unknown, not running,
 * not migrated or whose database does not accept connections, gets the "not available" answer.
 * <p>
 * {@code /health} without a code is the liveness check of the container (Docker health check); it reads no business
 * data. With a code it is the health of that business.
 */
class BusinessFilter extends OncePerRequestFilter {

	static final String HEADER = "X-Pos-Business";

	private final BusinessRegistry registry;

	BusinessFilter(BusinessRegistry registry) {
		this.registry = registry;
	}

	@Override
	protected boolean shouldNotFilter(HttpServletRequest request) {
		return ManagementPortFilter.internalPath(request);
	}

	@Override
	protected boolean shouldNotFilterAsyncDispatch() {
		return false;
	}

	@Override
	protected boolean shouldNotFilterErrorDispatch() {
		return false;
	}

	@Override
	protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
			throws ServletException, IOException {
		String code = request.getHeader(HEADER);
		if (code == null || code.isBlank()) {
			if ("/health".equals(ManagementPortFilter.path(request))) {
				chain.doFilter(request, response);
				return;
			}
			BusinessProblems.writeNotAvailable(response);
			return;
		}
		code = code.trim();
		if (registry.answer(code) != BusinessRegistry.Answer.SERVE) {
			BusinessProblems.writeNotAvailable(response);
			return;
		}
		try {
			BusinessContext.call(code, () -> {
				chain.doFilter(request, response);
				return null;
			});
		}
		catch (Exception ex) {
			// E.g. the session lookup of the authentication filter found the database gone.
			if (BusinessUnavailableException.databaseGone(ex) && !response.isCommitted()) {
				registry.connectionLost(code);
				response.resetBuffer();
				BusinessProblems.writeNotAvailable(response);
				return;
			}
			switch (ex) {
				case IOException io -> throw io;
				case ServletException se -> throw se;
				case RuntimeException re -> throw re;
				default -> throw new ServletException(ex);
			}
		}
	}

	@Override
	protected void doFilterNestedErrorDispatch(HttpServletRequest request, HttpServletResponse response,
			FilterChain chain) throws ServletException, IOException {
		doFilterInternal(request, response, chain);
	}

}
