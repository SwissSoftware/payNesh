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

import ch.paynesh.pos.business.PerBusiness;
import ch.paynesh.pos.business.PerBusinessState;

/**
 * Failed logins per network address (spec staff-access, "Brute-force protection"; change cloud-hosting, design D7):
 * after {@link #MAX_FAILURES} failures within {@link #WINDOW}, every login from that address is rejected for
 * {@link #BLOCK}. Successful logins do not count. Kept in memory, and losing the counters on a restart is acceptable.
 * Counted per business and address: a block at one business does not affect another on a shared backend (change
 * share-hosted-backend, design D6).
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
	private static final class Counters {

		final Map<String, Deque<Instant>> failures = new HashMap<>();

		final Map<String, Instant> blockedUntil = new HashMap<>();

	}

	private final PerBusiness<Counters> counters;

	public LoginAddressLimit(PerBusinessState perBusiness) {
		this.counters = perBusiness.create(Counters::new);
	}

	/** Whether logins from {@code address} are currently rejected. */
	public boolean blocked(String address, Instant now) {
		Counters c = counters.get();
		synchronized (c) {
			Instant until = c.blockedUntil.get(key(address));
			if (until == null) {
				return false;
			}
			if (now.isBefore(until)) {
				return true;
			}
			c.blockedUntil.remove(key(address));
			c.failures.remove(key(address));
			return false;
		}
	}

	/** Counts a failed login from {@code address} and starts the block when the limit is reached. */
	public void failed(String address, Instant now) {
		Counters c = counters.get();
		synchronized (c) {
			failed(c, key(address), now);
		}
	}

	private static void failed(Counters c, String key, Instant now) {
		Map<String, Deque<Instant>> failures = c.failures;
		Map<String, Instant> blockedUntil = c.blockedUntil;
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

	/** Forgets everything of every business; for tests. */
	public void reset() {
		counters.clear();
	}

	private static void prune(Counters c, Instant now) {
		for (Iterator<Map.Entry<String, Deque<Instant>>> it = c.failures.entrySet().iterator(); it.hasNext();) {
			Map.Entry<String, Deque<Instant>> entry = it.next();
			dropOlderThanWindow(entry.getValue(), now);
			if (entry.getValue().isEmpty() && !c.blockedUntil.containsKey(entry.getKey())) {
				it.remove();
			}
		}
		c.blockedUntil.values().removeIf(until -> !now.isBefore(until));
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
