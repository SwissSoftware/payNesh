package ch.paynesh.pos.auth;

import java.time.Duration;
import java.time.Instant;
import java.util.ArrayDeque;
import java.util.Deque;
import java.util.HashMap;
import java.util.Iterator;
import java.util.Map;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.tenant.TenantScoped;
import ch.paynesh.pos.tenant.Tenants;

/**
 * Failed logins per network address (spec staff-access, "Brute-force protection"; change cloud-hosting, design D7):
 * after {@link #MAX_FAILURES} failures within {@link #WINDOW}, every login from that address is rejected for
 * {@link #BLOCK}. Successful logins do not count. Kept in memory per business, so failures at one business of a shared
 * backend do not block the address at another (spec hosted-installations, "Login limits per business"); losing the
 * counters on a restart is acceptable.
 */
@Component
public class LoginAddressLimit {

	static final int MAX_FAILURES = 20;

	static final Duration WINDOW = Duration.ofMinutes(15);

	static final Duration BLOCK = Duration.ofMinutes(15);

	/** Above this many tracked addresses, entries without recent failures are dropped. */
	private static final int PRUNE_ABOVE = 10_000;

	private static final Logger log = LoggerFactory.getLogger(LoginAddressLimit.class);

	/** The counters of one business. */
	private record Counters(Map<String, Deque<Instant>> failures, Map<String, Instant> blockedUntil) {

		Counters() {
			this(new HashMap<>(), new HashMap<>());
		}

	}

	private final TenantScoped<Counters> counters;

	public LoginAddressLimit(Tenants tenants) {
		this.counters = tenants.scoped(Counters::new);
	}

	/** Whether logins from {@code address} are currently rejected. */
	public synchronized boolean blocked(String address, Instant now) {
		Counters c = counters.get();
		var failures = c.failures();
		var blockedUntil = c.blockedUntil();
		Instant until = blockedUntil.get(key(address));
		if (until == null) {
			return false;
		}
		if (now.isBefore(until)) {
			return true;
		}
		blockedUntil.remove(key(address));
		failures.remove(key(address));
		return false;
	}

	/** Counts a failed login from {@code address} and starts the block when the limit is reached. */
	public synchronized void failed(String address, Instant now) {
		String key = key(address);
		Counters c = counters.get();
		var failures = c.failures();
		var blockedUntil = c.blockedUntil();
		Deque<Instant> recent = failures.computeIfAbsent(key, k -> new ArrayDeque<>());
		dropOlderThanWindow(recent, now);
		recent.addLast(now);
		if (recent.size() >= MAX_FAILURES && !blockedUntil.containsKey(key)) {
			blockedUntil.put(key, now.plus(BLOCK));
			log.warn("Logins from {} rejected for {} after {} failed attempts within {}", key, BLOCK, MAX_FAILURES,
					WINDOW);
		}
		if (failures.size() > PRUNE_ABOVE) {
			prune(c, now);
		}
	}

	/** Forgets everything; for tests. */
	public synchronized void reset() {
		for (Counters c : counters.all()) {
			c.failures().clear();
			c.blockedUntil().clear();
		}
	}

	private static void prune(Counters c, Instant now) {
		var failures = c.failures();
		var blockedUntil = c.blockedUntil();
		for (Iterator<Map.Entry<String, Deque<Instant>>> it = failures.entrySet().iterator(); it.hasNext();) {
			Map.Entry<String, Deque<Instant>> entry = it.next();
			dropOlderThanWindow(entry.getValue(), now);
			if (entry.getValue().isEmpty() && !blockedUntil.containsKey(entry.getKey())) {
				it.remove();
			}
		}
		blockedUntil.values().removeIf(until -> !now.isBefore(until));
	}

	private static void dropOlderThanWindow(Deque<Instant> recent, Instant now) {
		Instant from = now.minus(WINDOW);
		while (!recent.isEmpty() && !recent.peekFirst().isAfter(from)) {
			recent.removeFirst();
		}
	}

	private static String key(String address) {
		return address == null || address.isBlank() ? "unknown" : address.trim();
	}

}
