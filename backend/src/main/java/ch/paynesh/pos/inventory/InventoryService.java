package ch.paynesh.pos.inventory;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import ch.paynesh.pos.common.ApiException;
import ch.paynesh.pos.inventory.InventoryRepository.Movement;
import ch.paynesh.pos.inventory.InventoryRepository.StockItem;

/**
 * Stock per menu item (spec inventory; change add-optional-inventory). Every change locks the item row and writes a
 * journal entry with the staff member who caused it (design D1, D2). Callers check that the feature {@code inventory}
 * is on: admin requests through the feature gate, order sending and cancelling through the locked feature set.
 */
@Service
public class InventoryService {

	public static final int MAX_STOCK = 99_999;

	public static final int MAX_TEXT = 140;

	static final int MAX_DAYS = 366;

	private final InventoryRepository repository;

	private final Clock clock;

	private final ZoneId zone;

	public InventoryService(InventoryRepository repository, Clock clock, @Value("${pos.time-zone}") ZoneId zone) {
		this.repository = repository;
		this.clock = clock;
		this.zone = zone;
	}

	// --- reading

	public List<StockItem> items() {
		return repository.findAll();
	}

	public List<Long> soldOutIds() {
		return repository.findSoldOutIds();
	}

	/** A period of local dates; both default to the current month, at most 366 days (spec inventory). */
	public record Period(LocalDate from, LocalDate to) {
	}

	public Period period(LocalDate from, LocalDate to) {
		LocalDate today = LocalDate.ofInstant(clock.instant(), zone);
		LocalDate start = from != null ? from : (to != null ? to.withDayOfMonth(1) : today.withDayOfMonth(1));
		LocalDate end = to != null ? to : start.withDayOfMonth(start.lengthOfMonth());
		if (end.isBefore(start)) {
			throw ApiException.validation("to", "validation.period.endBeforeStart");
		}
		if (ChronoUnit.DAYS.between(start, end) + 1 > MAX_DAYS) {
			throw ApiException.validation("to", "validation.period.tooLong", MAX_DAYS);
		}
		return new Period(start, end);
	}

	/** Journal entries of the period, of one item or all, newest first (spec inventory, "Movement journal"). */
	public List<Movement> movements(Period period, Long itemId) {
		return repository.findMovements(period.from().atStartOfDay(zone).toInstant(),
				period.to().plusDays(1).atStartOfDay(zone).toInstant(), itemId);
	}

	// --- admin changes

	/**
	 * Turns tracking on with a starting stock and an optional minimum stock; writes a {@code start} entry (spec
	 * inventory, "Stock tracking per item"). On an item that is already tracked, only the minimum stock changes.
	 */
	@Transactional
	public StockItem startTracking(long itemId, BigDecimal stock, BigDecimal minStock, long staffId) {
		StockItem item = lock(itemId);
		Integer min = minStock == null ? null : pieces(minStock, "minStock", 0);
		if (item.tracked()) {
			repository.update(itemId, true, item.stock(), min);
			return lock(itemId);
		}
		if (stock == null) {
			throw ApiException.validation("stock", "validation.stock.required");
		}
		int start = pieces(stock, "stock", 0);
		repository.update(itemId, true, start, min);
		StockItem tracked = lock(itemId);
		repository.insertMovement(clock.instant(), tracked, "start", start, start, staffId, null, null, null);
		return tracked;
	}

	/** Makes the item unlimited again; stock values and the journal stay (spec inventory, "Tracking off"). */
	@Transactional
	public StockItem stopTracking(long itemId) {
		StockItem item = lock(itemId);
		if (item.tracked()) {
			repository.update(itemId, false, item.stock(), item.minStock());
		}
		return lock(itemId);
	}

	/** Sets or clears the minimum stock of a tracked item. */
	@Transactional
	public StockItem setMinStock(long itemId, BigDecimal minStock) {
		StockItem item = tracked(lock(itemId));
		Integer min = minStock == null ? null : pieces(minStock, "minStock", 0);
		repository.update(itemId, true, item.stock(), min);
		return lock(itemId);
	}

	/** Adds 1 to 99 999 pieces with an optional note (spec inventory, "Goods receipt"). */
	@Transactional
	public StockItem receipt(long itemId, BigDecimal qty, String note, long staffId) {
		StockItem item = tracked(lock(itemId));
		if (qty == null) {
			throw ApiException.validation("qty", "validation.receipt.range");
		}
		int added = pieces(qty, "qty", 1, "validation.receipt.range");
		String text = optionalText(note, "note");
		int after = item.stock() + added;
		if (after > MAX_STOCK) {
			throw ApiException.validation("qty", "validation.receipt.overMax", String.valueOf(MAX_STOCK - item.stock()));
		}
		repository.updateStock(itemId, after);
		repository.insertMovement(clock.instant(), item, "receipt", added, after, staffId, text, null, null);
		return lock(itemId);
	}

	/** Sets the counted stock with a required reason; records the difference (spec inventory, "Stock count"). */
	@Transactional
	public StockItem count(long itemId, BigDecimal stock, String reason, long staffId) {
		StockItem item = tracked(lock(itemId));
		Map<String, ApiException.Text> errors = new LinkedHashMap<>();
		Integer counted = null;
		if (stock == null) {
			errors.put("stock", new ApiException.Text("validation.stock.range"));
		}
		else {
			try {
				counted = pieces(stock, "stock", 0);
			}
			catch (ApiException ex) {
				errors.putAll(ex.fieldErrors());
			}
		}
		String text = reason == null || reason.isBlank() ? null : reason.trim();
		if (text == null) {
			errors.put("reason", new ApiException.Text("validation.required"));
		}
		else if (text.length() > MAX_TEXT) {
			errors.put("reason", new ApiException.Text("validation.maxLength", MAX_TEXT));
		}
		if (!errors.isEmpty()) {
			throw ApiException.validation(errors);
		}
		repository.updateStock(itemId, counted);
		repository.insertMovement(clock.instant(), item, "count", counted - item.stock(), counted, staffId, text, null,
				null);
		return lock(itemId);
	}

	// --- orders

	/** The tracked items of an order with their total quantity, locked until the send ends (design D2). */
	public record Reservation(List<Reserved> items) {
	}

	public record Reserved(StockItem item, int qty) {
	}

	/** One item that has less stock than ordered, for the conflict details. */
	public record Shortage(long menuItemId, String name, int available) {
	}

	/**
	 * Locks the tracked items of an order in id order and rejects the whole order if any has less available stock
	 * (stock minus reservations of orders waiting for payment) than its total quantity (spec inventory, "Not enough
	 * stock rejects the order" and "Reserved stock is not available"; change self-ordering, design D5). Changes nothing;
	 * see {@link #recordSale} and {@link #hold}.
	 */
	public Reservation reserve(Map<Long, Integer> qtyByItem) {
		Map<Long, Integer> sorted = new TreeMap<>(qtyByItem);
		List<Reserved> reserved = new ArrayList<>();
		List<Shortage> shortages = new ArrayList<>();
		for (StockItem item : repository.lockTracked(sorted.keySet())) {
			int qty = sorted.get(item.id());
			if (item.available() < qty) {
				shortages.add(new Shortage(item.id(), item.name(), item.available()));
			}
			reserved.add(new Reserved(item, qty));
		}
		if (!shortages.isEmpty()) {
			throw ApiException.conflict("error.order.insufficientStock", shortageText(shortages))
				.with("insufficientStock", shortages);
		}
		return new Reservation(reserved);
	}

	/**
	 * Holds the checked quantities for a guest order waiting for payment, without changing the stock or the journal
	 * (spec inventory, "Guest orders reserve stock"). The items are still locked by {@link #reserve}.
	 */
	public void hold(Reservation reservation, long orderId) {
		for (Reserved r : reservation.items()) {
			repository.insertReservation(orderId, r.item().id(), r.qty());
		}
	}

	/**
	 * Turns the reservation of a paid guest order into a sale (spec inventory, "Payment turns the reservation into a
	 * sale"; design D5). Never rejects: a stock lower than ordered goes to 0 and the entry notes the ordered quantity;
	 * untracked items do not change. {@code qtyByItem} are the order's quantities; {@code clampedNote} gives the note
	 * for an ordered quantity. The caller holds the order lock; items are locked after it, in id order.
	 */
	public void captureReservation(long orderId, Map<Long, Integer> qtyByItem,
			java.util.function.IntFunction<String> clampedNote) {
		repository.deleteReservations(orderId);
		Instant now = clock.instant();
		Map<Long, Integer> sorted = new TreeMap<>(qtyByItem);
		for (StockItem item : repository.lockTracked(sorted.keySet())) {
			int ordered = sorted.get(item.id());
			int sold = Math.min(ordered, item.stock());
			int after = item.stock() - sold;
			repository.updateStock(item.id(), after);
			repository.insertMovement(now, item, "sale", -sold, after, null, sold < ordered ? clampedNote.apply(ordered)
					: null, orderId, null);
		}
	}

	/** Releases the reservation of an expired order; stock and journal stay (spec inventory, "Expiry releases ..."). */
	public void releaseReservation(long orderId) {
		repository.deleteReservations(orderId);
	}

	/** Reduces the stock of the reserved items and writes one {@code sale} entry per item with the order. */
	public void recordSale(Reservation reservation, long orderId, long staffId) {
		Instant now = clock.instant();
		for (Reserved r : reservation.items()) {
			int after = r.item().stock() - r.qty();
			repository.updateStock(r.item().id(), after);
			repository.insertMovement(now, r.item(), "sale", -r.qty(), after, staffId, null, orderId, null);
		}
	}

	/** A cancelled order line. */
	public record CancelledLine(long lineId, long menuItemId, int qty) {
	}

	/**
	 * Adds cancelled lines back, but only what the order's sale of the item deducted and no earlier cancellation has
	 * added back, and only while the item is tracked (spec inventory, "Cancelling restocks"; design D3). The caller
	 * holds the order lock, so items are locked after the order as in every path (design D2).
	 */
	public void restock(long orderId, List<CancelledLine> lines, long staffId) {
		Instant now = clock.instant();
		for (CancelledLine line : lines) {
			StockItem item = repository.lock(line.menuItemId()).orElse(null);
			if (item == null || !item.tracked()) {
				continue;
			}
			int back = Math.min(line.qty(), repository.unreversedSale(orderId, item.id()));
			back = Math.min(back, MAX_STOCK - item.stock());
			if (back <= 0) {
				continue;
			}
			int after = item.stock() + back;
			repository.updateStock(item.id(), after);
			repository.insertMovement(now, item, "cancel", back, after, staffId, null, orderId, line.lineId());
		}
	}

	// --- helpers

	private StockItem lock(long itemId) {
		return repository.lock(itemId).orElseThrow(() -> ApiException.notFound("menuItem"));
	}

	private static StockItem tracked(StockItem item) {
		if (!item.tracked()) {
			throw ApiException.validation("tracked", "validation.stock.notTracked", item.name());
		}
		return item;
	}

	private static int pieces(BigDecimal value, String field, int min) {
		return pieces(value, field, min, "validation.stock.range");
	}

	/** A whole number from {@code min} to 99 999 (spec inventory, "Stock values"). */
	private static int pieces(BigDecimal value, String field, int min, String key) {
		BigDecimal v = value.stripTrailingZeros();
		if (v.scale() > 0 || v.compareTo(BigDecimal.valueOf(min)) < 0
				|| v.compareTo(BigDecimal.valueOf(MAX_STOCK)) > 0) {
			throw ApiException.validation(field, key);
		}
		return v.intValueExact();
	}

	private static String optionalText(String value, String field) {
		String v = value == null || value.isBlank() ? null : value.trim();
		if (v != null && v.length() > MAX_TEXT) {
			throw ApiException.validation(field, "validation.maxLength", MAX_TEXT);
		}
		return v;
	}

	/** "Cola (1 left), Tiramisu (0 left)" in the business language. */
	private static ApiException.Text shortageText(List<Shortage> shortages) {
		ApiException.Text text = null;
		for (Shortage s : shortages) {
			var one = new ApiException.Text("error.order.insufficientStock.item", s.name(),
					String.valueOf(s.available()));
			text = text == null ? one : new ApiException.Text("error.order.insufficientStock.join", text, one);
		}
		return text;
	}

}
