package ch.paynesh.pos.tenant;

import java.io.IOException;
import java.net.InetAddress;
import java.nio.charset.StandardCharsets;
import java.util.Locale;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.MediaType;
import org.springframework.web.filter.OncePerRequestFilter;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/**
 * Binds the business of each request (design D2), before Spring Security and the idempotency filter.
 *
 * <p>
 * Single mode: the implicit business. Shared mode: the business named by {@value #HEADER}, which Caddy sets for each
 * subdomain and overwrites when a client sends it. The header counts only when the request came from a trusted proxy
 * (a private or loopback address, or a request whose client address Tomcat took from {@code X-Forwarded-For}, which it
 * only does for such proxies). Without a business the request gets 404, except {@code /health}, which then reports the
 * process for the container health check. An unknown business gets 404, one that is not ready 503 with
 * {@code Retry-After}. A {@code Host} that does not start with {@code <code>.} is logged (defence in depth).
 */
public class TenantFilter extends OncePerRequestFilter {

	public static final String HEADER = "X-Paynesh-Business";

	/** Set by Tomcat's {@code RemoteIpValve} when it took the client address from a trusted proxy's header. */
	public static final String FORWARDED_ATTRIBUTE = "org.apache.tomcat.request.forwarded";

	static final String RETRY_AFTER_SECONDS = "10";

	/** On 503: why the business does not serve, {@code starting}, {@code failed}, or {@code removing}. */
	public static final String STATE_HEADER = "X-Paynesh-Business-State";

	private static final Logger log = LoggerFactory.getLogger(TenantFilter.class);

	private final Tenants tenants;

	private final TenantLifecycle lifecycle;

	/** {@code lifecycle} is null in single mode. */
	public TenantFilter(Tenants tenants, TenantLifecycle lifecycle) {
		this.tenants = tenants;
		this.lifecycle = lifecycle;
	}

	@Override
	protected boolean shouldNotFilterAsyncDispatch() {
		return false;
	}

	@Override
	protected boolean shouldNotFilterErrorDispatch() {
		// Error pages render texts in the business language, so they need the business too.
		return false;
	}

	@Override
	protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
			throws ServletException, IOException {
		if (!tenants.isShared()) {
			try (Tenants.Binding ignored = Tenants.bind(tenants.current())) {
				chain.doFilter(request, response);
			}
			return;
		}
		String code = businessOf(request);
		if (code == null) {
			if ("/health".equals(path(request))) {
				chain.doFilter(request, response); // the process itself
			}
			else {
				problem(response, HttpServletResponse.SC_NOT_FOUND, "Not Found", "No business for this address.");
			}
			return;
		}
		TenantLifecycle.Entry entry = lifecycle.find(code).orElse(null);
		if (entry == null) {
			log.warn("Request for unknown business {} rejected", code);
			problem(response, HttpServletResponse.SC_NOT_FOUND, "Not Found", "No business for this address.");
			return;
		}
		if (!entry.enter()) {
			response.setHeader("Retry-After", RETRY_AFTER_SECONDS);
			response.setHeader(STATE_HEADER, entry.state().name().toLowerCase(Locale.ROOT));
			problem(response, HttpServletResponse.SC_SERVICE_UNAVAILABLE, "Service Unavailable",
					"This business is not available at the moment.");
			return;
		}
		try (Tenants.Binding ignored = Tenants.bind(entry.tenant())) {
			checkHost(request, code);
			chain.doFilter(request, response);
		}
		finally {
			entry.leave();
		}
	}

	/** The business code from the header of a trusted proxy, or null. */
	static String businessOf(HttpServletRequest request) {
		String value = request.getHeader(HEADER);
		if (value == null || value.isBlank()) {
			return null;
		}
		if (!fromTrustedProxy(request)) {
			log.warn("{} from untrusted address {} ignored", HEADER, request.getRemoteAddr());
			return null;
		}
		return value.trim().toLowerCase(Locale.ROOT);
	}

	static boolean fromTrustedProxy(HttpServletRequest request) {
		if (Boolean.TRUE.equals(request.getAttribute(FORWARDED_ATTRIBUTE))) {
			return true;
		}
		try {
			InetAddress address = InetAddress.ofLiteral(request.getRemoteAddr());
			byte[] b = address.getAddress();
			boolean uniqueLocalV6 = b.length == 16 && (b[0] & 0xfe) == 0xfc;
			return address.isLoopbackAddress() || address.isSiteLocalAddress() || address.isLinkLocalAddress()
					|| uniqueLocalV6;
		}
		catch (IllegalArgumentException | NullPointerException ex) {
			return false;
		}
	}

	private static void checkHost(HttpServletRequest request, String code) {
		String host = request.getHeader("Host");
		if (host == null) {
			return;
		}
		host = host.toLowerCase(Locale.ROOT).replaceFirst(":\\d+$", "");
		// Names without a dot are internal (localhost, the compose service); addresses are not subdomains.
		boolean internal = !host.contains(".") || host.startsWith("[") || host.matches("[0-9.]+");
		if (!internal && !host.startsWith(code + ".")) {
			log.warn("Request for business {} arrived with Host {}; check the Caddy configuration", code, host);
		}
	}

	private static String path(HttpServletRequest request) {
		return request.getRequestURI().substring(request.getContextPath().length());
	}

	/** Plain RFC 9457 problem; texts in the business language need a business, which these requests lack. */
	private static void problem(HttpServletResponse response, int status, String title, String detail)
			throws IOException {
		response.setStatus(status);
		response.setContentType(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
		response.setCharacterEncoding(StandardCharsets.UTF_8.name());
		response.getWriter()
			.write("{\"type\":\"about:blank\",\"title\":\"" + title + "\",\"status\":" + status + ",\"detail\":\""
					+ detail + "\"}");
	}

}
