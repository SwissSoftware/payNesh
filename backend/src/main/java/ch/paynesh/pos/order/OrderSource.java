package ch.paynesh.pos.order;

import com.fasterxml.jackson.annotation.JsonValue;

/** Who placed an order (spec order-taking, "Orders from guests"; change self-ordering, design D1). */
public enum OrderSource {

	STAFF, GUEST;

	@JsonValue
	public String dbValue() {
		return name().toLowerCase();
	}

	public static OrderSource fromDb(String value) {
		return valueOf(value.toUpperCase());
	}

}
