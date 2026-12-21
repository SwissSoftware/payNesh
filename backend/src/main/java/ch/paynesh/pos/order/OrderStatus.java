package ch.paynesh.pos.order;

import com.fasterxml.jackson.annotation.JsonCreator;
import com.fasterxml.jackson.annotation.JsonValue;

/**
 * Guest orders wait for payment until a captured payment makes them sent, or they expire (change self-ordering,
 * design D1). Only sent and voided orders appear in the history, reports, exports, station lists, and invoices.
 */
public enum OrderStatus {

	PENDING_PAYMENT, EXPIRED, SENT, VOIDED;

	@JsonValue
	public String dbValue() {
		return name().toLowerCase();
	}

	/** Sent or voided: the order was printed and counts (spec order-taking, "Guest orders in the order history"). */
	public boolean visible() {
		return this == SENT || this == VOIDED;
	}

	@JsonCreator
	public static OrderStatus fromDb(String value) {
		return valueOf(value.toUpperCase());
	}

}
