package ch.paynesh.pos.guest;

import java.time.Clock;
import java.time.Duration;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.order.OrderRepository;

/**
 * Background work for guest orders (spec self-ordering, "Order waiting for payment", "Guest name retention"; change
 * self-ordering, design D4, D12): expires orders not paid within 15 minutes, asks the provider about orders waiting
 * longer than 2 minutes so a lost notification still prints, and removes guest names after 90 days. Tests switch the
 * schedule off and call these methods directly.
 */
@Component
public class GuestOrderJobs {

	static final Duration RECONCILE_AFTER = Duration.ofMinutes(2);

	static final Duration NAME_RETENTION = Duration.ofDays(90);

	private static final Logger log = LoggerFactory.getLogger(GuestOrderJobs.class);

	private final GuestOrderService service;

	private final OrderRepository orders;

	private final Clock clock;

	public GuestOrderJobs(GuestOrderService service, OrderRepository orders, Clock clock) {
		this.service = service;
		this.orders = orders;
		this.clock = clock;
	}

	/**
	 * First asks the provider about every order waiting longer than 2 minutes (a capture that arrives late is still
	 * accepted), then expires those whose time ran out.
	 */
	public void reconcileAndExpire() {
		for (long id : orders.findPendingCreatedBefore(clock.instant().minus(RECONCILE_AFTER))) {
			try {
				service.refresh(id);
			}
			catch (RuntimeException ex) {
				log.warn("Reconciling guest order {} failed", id, ex);
			}
		}
		int expired = service.expireDue();
		if (expired > 0) {
			log.info("{} guest order(s) expired without payment", expired);
		}
	}

	/** Removes the names of guest orders sent or expired more than 90 days ago. */
	public void removeOldGuestNames() {
		int removed = orders.removeGuestNames(clock.instant().minus(NAME_RETENTION));
		if (removed > 0) {
			log.info("Removed the guest names of {} order(s) older than 90 days", removed);
		}
	}

}
