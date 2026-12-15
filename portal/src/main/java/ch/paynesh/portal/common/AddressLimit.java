package ch.paynesh.portal.common;

import java.net.Inet6Address;
import java.net.InetAddress;
import java.net.UnknownHostException;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayDeque;
import java.util.Arrays;
import java.util.Deque;
import java.util.HashMap;
import java.util.HexFormat;
import java.util.Map;

import org.springframework.stereotype.Component;

/**
 * At most {@link #MAX} accepted submissions per client address and kind within {@link #WINDOW} (spec
 * self-registration, "Protection against automated registrations"). In memory, like the login limit of backend/.
 */
@Component
public class AddressLimit {

	public static final int MAX = 5;

	static final Duration WINDOW = Duration.ofHours(1);

	private static final int PRUNE_ABOVE = 10_000;

	private final Map<String, Deque<Instant>> accepted = new HashMap<>();

	private final Clock clock;

	AddressLimit(Clock clock) {
		this.clock = clock;
	}

	/** Counts a submission and returns true, or returns false if the address has reached the limit. */
	public synchronized boolean tryAcquire(String kind, String address) {
		Instant from = clock.instant().minus(WINDOW);
		if (accepted.size() > PRUNE_ABOVE) {
			accepted.values().removeIf(times -> !times.peekLast().isAfter(from));
		}
		Deque<Instant> times = accepted.computeIfAbsent(kind + " " + network(address), k -> new ArrayDeque<>());
		while (!times.isEmpty() && !times.peekFirst().isAfter(from)) {
			times.removeFirst();
		}
		if (times.size() >= MAX) {
			return false;
		}
		times.addLast(clock.instant());
		return true;
	}

	/** Forgets everything; for tests. */
	public synchronized void reset() {
		accepted.clear();
	}

	/** An IPv6 connection usually owns a whole /64 network, so that counts as one address. */
	static String network(String address) {
		if (address == null || !address.contains(":")) {
			return String.valueOf(address);
		}
		try {
			// Only a literal address contains a colon, so this does not ask a name server.
			if (InetAddress.getByName(address) instanceof Inet6Address v6) {
				return HexFormat.of().formatHex(Arrays.copyOf(v6.getAddress(), 8));
			}
		}
		catch (UnknownHostException ex) {
			// Not an address; used as it is.
		}
		return address;
	}

}
