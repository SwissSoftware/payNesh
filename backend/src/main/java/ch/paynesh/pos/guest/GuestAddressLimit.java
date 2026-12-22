package ch.paynesh.pos.guest;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayDeque;
import java.util.Deque;
import java.util.HashMap;
import java.util.Map;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.business.PerBusiness;
import ch.paynesh.pos.business.PerBusinessState;

/**
 * Requests to the public guest endpoints per network address (spec self-ordering, "Public endpoints are limited";
 * change self-ordering, design D7). More than {@link #MAX_SUBMITS} cart submits or {@link #MAX_READS} reads within
 * {@link #WINDOW} block that kind of request from the address for {@link #BLOCK}. Kept in memory like
 * {@code LoginAddressLimit}: per business and address (change share-hosted-backend, design D6), and a restart may reset
 * the counters.
 */
@Component
public class GuestAddressLimit {

	public enum Kind {
		SUBMIT, READ
	}

	static final int MAX_SUBMITS = 30;

	static final int MAX_READS = 300;

	static final Duration WINDOW = Duration.ofMinutes(15);

	static final Duration BLOCK = Duration.ofMinutes(15);

	private static final int PRUNE_ABOVE = 10_000;

	private static final Logger log = LoggerFactory.getLogger(GuestAddressLimit.class);

	/** The counters of one business. */
	private static final class Counters {

		final Map<String, Deque<Instant>> requests = new HashMap<>();

		final Map<String, Instant> blockedUntil = new HashMap<>();

	}

	private final PerBusiness<Counters> counters;

	private final Clock clock;

	public GuestAddressLimit(Clock clock, PerBusinessState perBusiness) {
		this.clock = clock;
		this.counters = perBusiness.create(Counters::new);
	}

	/** Counts one request and answers whether it may go on. */
	public boolean allow(String address, Kind kind) {
		Counters c = counters.get();
		synchronized (c) {
			return allow(c, address, kind);
		}
	}

	private boolean allow(Counters c, String address, Kind kind) {
		Map<String, Deque<Instant>> requests = c.requests;
		Map<String, Instant> blockedUntil = c.blockedUntil;
		Instant now = clock.instant();
		String key = kind + " " + (address == null || address.isBlank() ? "unknown" : address.trim());
		Instant until = blockedUntil.get(key);
		if (until != null) {
			if (now.isBefore(until)) {
				return false;
			}
			blockedUntil.remove(key);
			requests.remove(key);
		}
		Deque<Instant> recent = requests.computeIfAbsent(key, k -> new ArrayDeque<>());
		Instant from = now.minus(WINDOW);
		while (!recent.isEmpty() && !recent.peekFirst().isAfter(from)) {
			recent.removeFirst();
		}
		int max = kind == Kind.SUBMIT ? MAX_SUBMITS : MAX_READS;
		if (recent.size() >= max) {
			blockedUntil.put(key, now.plus(BLOCK));
			log.warn("Guest requests ({}) from {} rejected for {} after {} within {}", kind, key, BLOCK, max, WINDOW);
			return false;
		}
		recent.addLast(now);
		if (requests.size() > PRUNE_ABOVE) {
			requests.values().removeIf(d -> d.isEmpty() || !d.peekLast().isAfter(from));
			blockedUntil.values().removeIf(u -> !now.isBefore(u));
		}
		return true;
	}

	/** Forgets everything of every business; for tests. */
	public void reset() {
		counters.clear();
	}

}
