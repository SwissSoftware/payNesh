package ch.paynesh.pos.guest;

import org.springframework.stereotype.Service;

import ch.paynesh.pos.payment.PaymentSettingsService;
import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.settings.SettingsService;
import ch.paynesh.pos.table.DiningTable;

/**
 * Which order a QR code allows (spec self-ordering, "Order from a table QR code", "Order for pickup at the counter";
 * change self-ordering, design D7, D8). With {@code tables} on, only active tables' QR codes allow ordering; with
 * {@code tables} off, only the business QR code.
 */
@Service
public class GuestEntryService {

	/**
	 * {@code OK}: ordering is possible. {@code NOT_AVAILABLE}: self-ordering is off or no payment provider is
	 * configured. {@code INVALID_CODE}: unknown, regenerated, or deactivated table token. {@code SCAN_TABLE_CODE}:
	 * business QR code while tables are on. {@code ORDER_WITH_STAFF}: table QR code while tables are off.
	 */
	public enum State {
		OK, NOT_AVAILABLE, INVALID_CODE, SCAN_TABLE_CODE, ORDER_WITH_STAFF
	}

	/** {@code table} is set for a table QR code, null for the counter. */
	public record Entry(State state, DiningTable table) {

		public boolean ok() {
			return state == State.OK;
		}

	}

	private final GuestRepository repository;

	private final SettingsService settings;

	private final PaymentSettingsService payments;

	public GuestEntryService(GuestRepository repository, SettingsService settings, PaymentSettingsService payments) {
		this.repository = repository;
		this.settings = settings;
		this.payments = payments;
	}

	public Entry resolve(String token) {
		if (!settings.enabled(Feature.SELF_ORDERING) || payments.configured().isEmpty()) {
			return new Entry(State.NOT_AVAILABLE, null);
		}
		boolean tables = settings.enabled(Feature.TABLES);
		String t = token == null ? "" : token.trim();
		if (t.isEmpty() || t.length() > 64) {
			return new Entry(State.INVALID_CODE, null);
		}
		var table = repository.findTableByToken(t);
		if (table.isPresent()) {
			if (!tables) {
				return new Entry(State.ORDER_WITH_STAFF, null);
			}
			return table.get().active() ? new Entry(State.OK, table.get()) : new Entry(State.INVALID_CODE, null);
		}
		if (t.equals(repository.businessToken())) {
			return tables ? new Entry(State.SCAN_TABLE_CODE, null) : new Entry(State.OK, null);
		}
		return new Entry(State.INVALID_CODE, null);
	}

}
