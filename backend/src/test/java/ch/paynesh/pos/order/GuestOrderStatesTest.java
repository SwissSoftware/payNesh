package ch.paynesh.pos.order;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.sql.Timestamp;
import java.time.Instant;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

/**
 * Spec order-taking, "Guest orders in the order history" (scenario "Unpaid and expired orders hidden") and "Void a
 * sent order" (scenario "Unpaid guest order cannot be voided"); change self-ordering, design D1.
 */
class GuestOrderStatesTest extends OrderTestSupport {

	String waiter;

	String admin;

	long beer;

	@BeforeEach
	void setUp() throws Exception {
		waiter = waiterToken();
		admin = adminToken();
		beer = item(category("Drinks"), "Beer", 600);
		clock.set("2026-12-21T11:00:00Z");
	}

	@Test
	void unpaidAndExpiredOrdersAreHidden() throws Exception {
		long sent = sendOrder(waiter, "5", line(beer, 1));
		long pending = guestOrder("pending_payment", "Mia", "k-pending");
		long expired = guestOrder("expired", "Tom", "k-expired");

		as(waiter, get("/orders")).andExpect(status().isOk())
			.andExpect(jsonPath("$", hasSize(1)))
			.andExpect(jsonPath("$[0].id").value(sent))
			.andExpect(jsonPath("$[0].source").value("staff"));
		as(waiter, get("/orders/" + pending)).andExpect(status().isNotFound());
		as(waiter, get("/orders/" + expired)).andExpect(status().isNotFound());

		String csv = as(admin, get("/exports/orders.csv?from=2026-12-21&to=2026-12-21")).andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString();
		assertThat(csv).doesNotContain("Mia").doesNotContain("Tom");
		assertThat(csv.lines().filter(l -> l.startsWith(sent + ";") || l.startsWith(sent + ",")).count()).isOne();
	}

	@Test
	void unpaidGuestOrderCannotBeVoided() throws Exception {
		long pending = guestOrder("pending_payment", "Mia", "k-pending");

		postJson(admin, "/admin/orders/" + pending + "/void", json("reason", "test")).andExpect(status().isConflict());

		assertThat(jdbc.sql("SELECT status FROM orders WHERE id = ?").param(pending).query(String.class).single())
			.isEqualTo("pending_payment");
		assertThat(printing.voids).isEmpty();
	}

	@Test
	void paidGuestOrderIsListedWithSourceAndGuestName() throws Exception {
		long paid = guestOrder("sent", "Mia", "k-sent");

		as(waiter, get("/orders")).andExpect(status().isOk())
			.andExpect(jsonPath("$", hasSize(1)))
			.andExpect(jsonPath("$[0].id").value(paid))
			.andExpect(jsonPath("$[0].source").value("guest"))
			.andExpect(jsonPath("$[0].guestName").value("Mia"))
			.andExpect(jsonPath("$[0].waiter").value("Mia"))
			.andExpect(jsonPath("$[0].total").value("6.00"));
		as(waiter, get("/orders/" + paid)).andExpect(status().isOk())
			.andExpect(jsonPath("$.guestName").value("Mia"))
			.andExpect(jsonPath("$.source").value("guest"));
	}

	private long guestOrder(String status, String name, String key) {
		Instant now = clock.instant();
		long id = jdbc.sql("""
				INSERT INTO orders (table_label, status, source, guest_name, guest_key, created_at, expires_at, sent_at)
				VALUES ('5', ?, 'guest', ?, ?, ?, ?, ?) RETURNING id""")
			.params(status, name, key, Timestamp.from(now), Timestamp.from(now.plusSeconds(900)),
					status.equals("sent") ? Timestamp.from(now) : null)
			.query(Long.class)
			.single();
		jdbc.sql("""
				INSERT INTO order_line (order_id, menu_item_id, name_snapshot, category_snapshot, unit_price_snapshot, qty)
				VALUES (?, ?, 'Beer', 'Drinks', 600, 1)""").params(id, beer).update();
		return id;
	}

}
