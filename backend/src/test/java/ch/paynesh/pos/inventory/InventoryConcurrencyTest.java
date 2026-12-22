package ch.paynesh.pos.inventory;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.CyclicBarrier;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import ch.paynesh.pos.auth.AuthenticatedStaff;
import ch.paynesh.pos.common.ApiException;
import ch.paynesh.pos.order.OrderService;
import ch.paynesh.pos.staff.Role;

/**
 * Scenario "Two waiters, one piece" (spec inventory, "Not enough stock rejects the order"; change
 * add-optional-inventory, design D2, task 3.2).
 */
class InventoryConcurrencyTest extends InventoryTestSupport {

	private static final int ITERATIONS = 20;

	@Autowired
	OrderService orders;

	@Test
	void twoWaitersOnePiece() throws Exception {
		long benId = createStaff("ben", Role.WAITER, "4712");
		long annaId = staffRepository.findByUsername("anna").orElseThrow().id();
		var waiters = List.of(new AuthenticatedStaff(annaId, "anna", "Anna", Role.WAITER, "a"),
				new AuthenticatedStaff(benId, "ben", "Ben", Role.WAITER, "b"));
		track(tiramisu, 0, null);
		track(cola, 99_999, null);
		ExecutorService pool = Executors.newFixedThreadPool(2);
		try {
			for (int i = 0; i < ITERATIONS; i++) {
				jdbc.sql("UPDATE menu_item SET stock_qty = 1 WHERE id = ?").param(tiramisu).update();
				long ordersBefore = jdbc.sql("SELECT count(*) FROM orders").query(Long.class).single();
				var barrier = new CyclicBarrier(2);
				List<CompletableFuture<Object>> results = new ArrayList<>();
				for (AuthenticatedStaff waiter : waiters) {
					results.add(CompletableFuture.supplyAsync(() -> {
						try {
							barrier.await(5, TimeUnit.SECONDS);
							return orders.send("12", null,
									List.of(new OrderService.NewLine(tiramisu, 1, null), new OrderService.NewLine(
											// A second tracked item in the opposite order checks lock ordering.
											cola, 1, null)),
									waiter);
						}
						catch (ApiException ex) {
							return ex;
						}
						catch (Exception ex) {
							throw new IllegalStateException(ex);
						}
					}, pool));
				}
				List<Object> outcomes = new ArrayList<>();
				for (var r : results) {
					outcomes.add(r.get(20, TimeUnit.SECONDS));
				}

				assertThat(outcomes).filteredOn(o -> o instanceof OrderService.OrderDetail).hasSize(1);
				ApiException rejected = (ApiException) outcomes.stream()
					.filter(o -> o instanceof ApiException)
					.findFirst()
					.orElseThrow();
				assertThat(rejected.detail().key()).isEqualTo("error.order.insufficientStock");
				@SuppressWarnings("unchecked")
				var shortages = (List<InventoryService.Shortage>) rejected.properties().get("insufficientStock");
				assertThat(shortages).containsExactly(new InventoryService.Shortage(tiramisu, "Tiramisu", 0));
				assertThat(stock(tiramisu)).isZero();
				assertThat(jdbc.sql("SELECT count(*) FROM orders").query(Long.class).single())
					.isEqualTo(ordersBefore + 1);
			}
		}
		finally {
			pool.shutdownNow();
		}
	}

}
