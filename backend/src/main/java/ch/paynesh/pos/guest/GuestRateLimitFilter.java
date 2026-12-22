package ch.paynesh.pos.guest;

import java.io.IOException;

import org.springframework.http.HttpStatus;
import org.springframework.web.filter.OncePerRequestFilter;

import ch.paynesh.pos.common.Problems;
import ch.paynesh.pos.common.Texts;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/** Applies {@link GuestAddressLimit} to {@code /guest/**}; POST is a submit, everything else a read (design D7). */
public class GuestRateLimitFilter extends OncePerRequestFilter {

	private final GuestAddressLimit limit;

	private final Texts texts;

	public GuestRateLimitFilter(GuestAddressLimit limit, Texts texts) {
		this.limit = limit;
		this.texts = texts;
	}

	@Override
	protected boolean shouldNotFilter(HttpServletRequest request) {
		String path = request.getRequestURI().substring(request.getContextPath().length());
		return !path.startsWith("/guest/");
	}

	@Override
	protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
			throws ServletException, IOException {
		var kind = "POST".equals(request.getMethod()) ? GuestAddressLimit.Kind.SUBMIT : GuestAddressLimit.Kind.READ;
		if (!limit.allow(request.getRemoteAddr(), kind)) {
			Problems.write(response, HttpStatus.TOO_MANY_REQUESTS, texts, "error.guest.tooManyRequests");
			return;
		}
		chain.doFilter(request, response);
	}

}
