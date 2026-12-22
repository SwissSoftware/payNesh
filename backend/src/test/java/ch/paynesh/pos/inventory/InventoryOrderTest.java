package ch.paynesh.pos.inventory;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsInAnyOrder;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

/**
 * Sending, cancelling, and voiding orders with tracked items (spec inventory, "Sending an order reduces stock", "Not
 * enough stock rejects the order", "Cancelling restocks"; change add-optional-inventory, tasks 3.1 and 3.3).
 */
class InventoryOrderTest extends InventoryTestSupport {

	private long orderCount() {
		return jdbc.sql("SELECT count(*) FROM orders").query(Long.class).single();
	}

	private void cancel(long order, long line) throws Exception {
		postJson(boss, "/admin/orders/" + order + "/lines/" + line + "/cancel", json("reason", "mistake"))
			.andExpect(status().isOk());
	}

	private void voidOrder(long order) throws Exception {
		postJson(boss, "/admin/orders/" + order + "/void", json("reason", "test")).andExpect(status().isOk());
	}

	// --- sending

	/** Scenario "Sale reduces stock": two lines of the same item give one sale entry. */
	@Test
	void saleReducesStock() throws Exception {
		track(cola, 24, null);

		long order = sendOrder(line(cola, 2), line(cola, 3));

		assertThat(stock(cola)).isEqualTo(19);
		assertThat(journal(cola)).containsExactly("start:24:24", "sale:-5:19");
		assertThat(jdbc.sql("SELECT order_id FROM stock_movement WHERE kind = 'sale'").query(Long.class).single())
			.isEqualTo(order);
	}

	/** Scenarios "Order without tracked items" and "Service stays unlimited". */
	@Test
	void orderWithoutTrackedItems() throws Exception {
		track(cola, 1, null);

		sendOrder(line(margherita, 3), line(fanta, 99));

		assertThat(movementCount()).isEqualTo(1);
		assertThat(stock(cola)).isEqualTo(1);
	}

	/** Scenario "Last pieces". */
	@Test
	void lastPieces() throws Exception {
		track(cola, 2, null);

		send(anna, line(cola, 3), line(margherita, 1)).andExpect(status().isConflict())
			.andExpect(jsonPath("$.detail").value("Not enough in stock: Cola (2 left)"))
			.andExpect(jsonPath("$.insufficientStock[0].menuItemId").value(cola))
			.andExpect(jsonPath("$.insufficientStock[0].name").value("Cola"))
			.andExpect(jsonPath("$.insufficientStock[0].available").value(2));

		assertThat(orderCount()).isZero();
		assertThat(stock(cola)).isEqualTo(2);
		assertThat(journal(cola)).containsExactly("start:2:2");
	}

	/** Scenario "Several items short". */
	@Test
	void severalItemsShort() throws Exception {
		track(cola, 1, null);
		track(tiramisu, 0, null);

		send(anna, line(tiramisu, 2), line(cola, 2)).andExpect(status().isConflict())
			.andExpect(jsonPath("$.detail").value("Not enough in stock: Cola (1 left), Tiramisu (0 left)"))
			.andExpect(jsonPath("$.insufficientStock[*].name", containsInAnyOrder("Cola", "Tiramisu")))
			.andExpect(jsonPath("$.insufficientStock[*].available", containsInAnyOrder(1, 0)));
		assertThat(orderCount()).isZero();
	}

	/** The rejection is in the business language. */
	@Test
	void rejectionInGerman() throws Exception {
		setLanguage(ch.paynesh.pos.settings.Language.DE);
		track(cola, 1, null);

		send(anna, line(cola, 2)).andExpect(status().isConflict())
			.andExpect(jsonPath("$.detail").value("Nicht genug an Lager: Cola (noch 1)"));
	}

	/** Scenario "Ordering with inventory off". */
	@Test
	void orderingWithInventoryOff() throws Exception {
		track(cola, 3, null);
		inventory(false);

		sendOrder(line(cola, 5));

		assertThat(stock(cola)).isEqualTo(3);
		assertThat(journal(cola)).containsExactly("start:3:3");
	}

	// --- cancelling

	/** Scenario "Cancel a line". */
	@Test
	void cancelALine() throws Exception {
		track(cola, 10, null);
		long order = sendOrder(line(cola, 3), line(margherita, 1));
		assertThat(stock(cola)).isEqualTo(7);

		cancel(order, lineId(order, "Cola"));

		assertThat(stock(cola)).isEqualTo(10);
		assertThat(journal(cola)).containsExactly("start:10:10", "sale:-3:7", "cancel:3:10");
		assertThat(jdbc.sql("SELECT order_id || ':' || order_line_id FROM stock_movement WHERE kind = 'cancel'")
			.query(String.class)
			.single()).isEqualTo(order + ":" + lineId(order, "Cola"));
	}

	/** Scenario "Void an order". */
	@Test
	void voidAnOrder() throws Exception {
		track(cola, 10, null);
		track(tiramisu, 4, null);
		long order = sendOrder(line(cola, 2), line(tiramisu, 1), line(margherita, 1));

		voidOrder(order);

		assertThat(stock(cola)).isEqualTo(10);
		assertThat(stock(tiramisu)).isEqualTo(4);
		assertThat(journal(cola)).endsWith("cancel:2:10");
		assertThat(journal(tiramisu)).endsWith("cancel:1:4");
	}

	/** Two lines of the same item, one cancelled and then the order voided: each restocks its own quantity. */
	@Test
	void cancelThenVoidRestocksEachLineOnce() throws Exception {
		track(cola, 10, null);
		long order = sendOrder(line(cola, 2), line(cola, 3));
		long first = jdbc.sql("SELECT min(id) FROM order_line WHERE order_id = ?").param(order).query(Long.class).single();

		cancel(order, first);
		voidOrder(order);

		assertThat(stock(cola)).isEqualTo(10);
		assertThat(journal(cola)).containsExactly("start:10:10", "sale:-5:5", "cancel:2:7", "cancel:3:10");
	}

	/** Scenario "Line sent before tracking". */
	@Test
	void lineSentBeforeTracking() throws Exception {
		long order = sendOrder(line(cola, 2));
		track(cola, 10, null);

		cancel(order, lineId(order, "Cola"));

		assertThat(stock(cola)).isEqualTo(10);
		assertThat(journal(cola)).containsExactly("start:10:10");
	}

	/** A line sent while inventory was off does not restock after it is switched on. */
	@Test
	void lineSentWhileInventoryOff() throws Exception {
		track(cola, 10, null);
		inventory(false);
		long order = sendOrder(line(cola, 2));
		inventory(true);

		voidOrder(order);

		assertThat(stock(cola)).isEqualTo(10);
	}

	/** Scenario "Cancel while inventory is off". */
	@Test
	void cancelWhileInventoryIsOff() throws Exception {
		track(cola, 10, null);
		long order = sendOrder(line(cola, 3));
		inventory(false);

		cancel(order, lineId(order, "Cola"));

		assertThat(stock(cola)).isEqualTo(7);
		assertThat(journal(cola)).containsExactly("start:10:10", "sale:-3:7");
	}

	/** Cancelling a line of an item that is no longer tracked changes nothing (spec: "only while tracked"). */
	@Test
	void cancelAfterTrackingOff() throws Exception {
		track(cola, 10, null);
		long order = sendOrder(line(cola, 3));
		jdbc.sql("UPDATE menu_item SET stock_tracked = FALSE WHERE id = ?").param(cola).update();

		cancel(order, lineId(order, "Cola"));

		assertThat(journal(cola)).containsExactly("start:10:10", "sale:-3:7");
	}

}
