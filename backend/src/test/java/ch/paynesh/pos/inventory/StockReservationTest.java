package ch.paynesh.pos.inventory;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.sql.Timestamp;
import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.transaction.support.TransactionTemplate;

import ch.paynesh.pos.common.ApiException;

/**
 * Spec inventory, "Guest orders reserve stock", "Reserved stock is not available", "Payment turns the reservation into
 * a sale", "Expiry releases the reservation" and "Counting below the reserved quantity" (change self-ordering, design
 * D5). Guest orders are inserted directly; the guest endpoints have their own tests.
 */
class StockReservationTest extends InventoryTestSupport {

	@Autowired
	InventoryService inventory;

	@Autowired
	TransactionTemplate tx;

	/** Scenario "Reserve on submit". */
	@Test
	void reserveOnSubmit() throws Exception {
		track(cola, 10, null);
		long order = pendingOrder("k1");

		reserveFor(order, Map.of(cola, 3));

		assertThat(stock(cola)).isEqualTo(10);
		assertThat(journal(cola)).containsExactly("start:10:10");
		as(boss, get("/admin/inventory/items")).andExpect(status().isOk())
			.andExpect(jsonPath("$.categories[0].items[?(@.name == 'Cola')].reserved").value(3))
			.andExpect(jsonPath("$.categories[0].items[?(@.name == 'Cola')].available").value(7))
			.andExpect(jsonPath("$.categories[0].items[?(@.name == 'Cola')].stock").value(10));
	}

	/** Scenario "Last pieces reserved by a guest". */
	@Test
	void lastPiecesReservedByAGuest() throws Exception {
		track(tiramisu, 1, null);
		reserveFor(pendingOrder("k1"), Map.of(tiramisu, 1));

		send(anna, line(tiramisu, 1)).andExpect(status().isConflict())
			.andExpect(jsonPath("$.insufficientStock[0].available").value(0));
		long second = pendingOrder("k2");
		assertThatThrownBy(() -> reserveFor(second, Map.of(tiramisu, 1))).isInstanceOf(ApiException.class);
		assertThat(stock(tiramisu)).isEqualTo(1);
	}

	/** Scenario "Sold out on the guest page" for the order screen; the guest page uses the same ids. */
	@Test
	void reservedPiecesAreSoldOut() throws Exception {
		track(tiramisu, 2, null);
		reserveFor(pendingOrder("k1"), Map.of(tiramisu, 2));

		assertThat(inventory.soldOutIds()).containsExactly(tiramisu);
		as(anna, get("/menu")).andExpect(status().isOk())
			.andExpect(jsonPath("$..items[?(@.name == 'Tiramisu')].soldOut").value(true))
			.andExpect(jsonPath("$..items[?(@.name == 'Cola')].soldOut").value(false));
	}

	/** A staff send that waits for a guest submit on the same item sees the new reservation. */
	@Test
	void concurrentStaffSendWaitsForTheGuestReservation() throws Exception {
		track(tiramisu, 1, null);
		long order = pendingOrder("k1");
		CountDownLatch reserved = new CountDownLatch(1);
		CountDownLatch release = new CountDownLatch(1);

		CompletableFuture<Void> guest = CompletableFuture.runAsync(() -> tx.executeWithoutResult(s -> {
			inventory.hold(inventory.reserve(Map.of(tiramisu, 1)), order);
			reserved.countDown();
			await(release);
		}));
		assertThat(reserved.await(10, TimeUnit.SECONDS)).isTrue();
		CompletableFuture<Integer> staff = CompletableFuture.supplyAsync(() -> {
			try {
				return send(anna, line(tiramisu, 1)).andReturn().getResponse().getStatus();
			}
			catch (Exception ex) {
				throw new IllegalStateException(ex);
			}
		});
		Thread.sleep(300);
		assertThat(staff).isNotDone();
		release.countDown();
		guest.get(10, TimeUnit.SECONDS);

		assertThat(staff.get(10, TimeUnit.SECONDS)).isEqualTo(409);
		assertThat(stock(tiramisu)).isEqualTo(1);
	}

	/** Scenario "Paid guest order". */
	@Test
	void paidGuestOrderTurnsTheReservationIntoASale() throws Exception {
		track(cola, 10, null);
		long order = pendingOrder("k1");
		reserveFor(order, Map.of(cola, 3));

		capture(order, Map.of(cola, 3));

		assertThat(stock(cola)).isEqualTo(7);
		assertThat(reservations()).isZero();
		assertThat(jdbc.sql("""
				SELECT kind || ':' || delta || ':' || order_id || ':' || coalesce(staff_id::text, '-') || ':'
				    || coalesce(note, '-') FROM stock_movement WHERE kind = 'sale'""").query(String.class).single())
			.isEqualTo("sale:-3:" + order + ":-:-");
	}

	/** Scenario "Stock counted lower during payment". */
	@Test
	void stockCountedLowerDuringPayment() throws Exception {
		track(cola, 10, null);
		long order = pendingOrder("k1");
		reserveFor(order, Map.of(cola, 3));
		inventory.count(cola, java.math.BigDecimal.ONE, "broken bottles", staffId("boss"));

		capture(order, Map.of(cola, 3));

		assertThat(stock(cola)).isZero();
		assertThat(journal(cola)).containsExactly("start:10:10", "count:-9:1", "sale:-1:0");
		assertThat(jdbc.sql("SELECT note FROM stock_movement WHERE kind = 'sale'").query(String.class).single())
			.isEqualTo("3 ordered");
	}

	/** Scenario "Item no longer tracked". */
	@Test
	void itemNoLongerTracked() throws Exception {
		track(cola, 10, null);
		long order = pendingOrder("k1");
		reserveFor(order, Map.of(cola, 3));
		inventory.stopTracking(cola);

		capture(order, Map.of(cola, 3));

		assertThat(stock(cola)).isEqualTo(10);
		assertThat(journal(cola)).containsExactly("start:10:10");
		assertThat(reservations()).isZero();
	}

	/** Scenario "Guest does not pay". */
	@Test
	void expiryReleasesTheReservation() throws Exception {
		track(cola, 10, null);
		long order = pendingOrder("k1");
		reserveFor(order, Map.of(cola, 3));

		tx.executeWithoutResult(s -> inventory.releaseReservation(order));

		assertThat(inventory.items().stream().filter(i -> i.id() == cola).findFirst().orElseThrow().available())
			.isEqualTo(10);
		assertThat(stock(cola)).isEqualTo(10);
		assertThat(journal(cola)).containsExactly("start:10:10");
	}

	/** Scenario "Count with reservations". */
	@Test
	void countBelowTheReservedQuantity() throws Exception {
		track(cola, 10, null);
		reserveFor(pendingOrder("k1"), Map.of(cola, 3));

		postJson(boss, "/admin/inventory/items/" + cola + "/counts", json("stock", 1, "reason", "counted"))
			.andExpect(status().isCreated())
			.andExpect(jsonPath("$.stock").value(1))
			.andExpect(jsonPath("$.reserved").value(3))
			.andExpect(jsonPath("$.available").value(0));

		assertThat(inventory.soldOutIds()).containsExactly(cola);
	}

	// --- helpers

	private long pendingOrder(String key) {
		return jdbc.sql("""
				INSERT INTO orders (table_label, status, source, guest_name, guest_key, created_at, expires_at)
				VALUES ('12', 'pending_payment', 'guest', 'Mia', ?, ?, ?) RETURNING id""")
			.params(key, Timestamp.from(clock.instant()), Timestamp.from(clock.instant().plusSeconds(900)))
			.query(Long.class)
			.single();
	}

	private void reserveFor(long order, Map<Long, Integer> qty) {
		tx.executeWithoutResult(s -> inventory.hold(inventory.reserve(qty), order));
	}

	private void capture(long order, Map<Long, Integer> qty) {
		tx.executeWithoutResult(s -> inventory.captureReservation(order, qty, n -> n + " ordered"));
	}

	private long reservations() {
		return jdbc.sql("SELECT count(*) FROM stock_reservation").query(Long.class).single();
	}

	private long staffId(String username) {
		return jdbc.sql("SELECT id FROM staff WHERE username = ?").param(username).query(Long.class).single();
	}

	private static void await(CountDownLatch latch) {
		try {
			latch.await(10, TimeUnit.SECONDS);
		}
		catch (InterruptedException ex) {
			Thread.currentThread().interrupt();
		}
	}

}
