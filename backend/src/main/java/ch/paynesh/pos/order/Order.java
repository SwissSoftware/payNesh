package ch.paynesh.pos.order;

import java.time.Instant;

/**
 * {@code voidedByName} and {@code voidedAtStationName} are set for a voided order (the station only if voided there).
 * An order may have a {@code tableLabel}, a customer, both, or neither, depending on the features enabled when it was
 * sent (change configurable-business-features, design D3);
 * {@code customerName} is "Deleted customer" for an anonymized customer.
 * <p>
 * A staff order has {@code sentBy}; a guest order has none and a {@code guestName} instead, which is null once removed
 * after the retention period. {@code sentAt} is null while a guest order waits for payment or after it expired, and
 * the time of capture once it is sent (change self-ordering, design D1).
 */
public record Order(long id, String tableLabel, OrderStatus status, Long sentBy, String sentByName, Instant sentAt,
		int version, String voidReason, String voidedByName, String voidedAtStationName, Long customerId,
		Integer customerNumber, String customerName, OrderSource source, String guestName) {

	public boolean guest() {
		return source == OrderSource.GUEST;
	}

}
