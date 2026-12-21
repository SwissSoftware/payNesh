package ch.paynesh.pos.guest;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.contains;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;
import org.springframework.test.web.servlet.ResultActions;

/**
 * Spec self-ordering, "Paid order is sent", "Order waiting for payment", "Guest name retention"; spec online-payment,
 * "Payment confirmation", "Verified payment notifications"; change self-ordering, tasks 4.4 to 4.6.
 */
@TestPropertySource(properties = "pos.printing.direct=false")
class GuestPaymentTest extends GuestTestSupport {

	@Autowired
	private GuestOrderJobs jobs;

	private ResultActions webhook(String json) throws Exception {
		return mvc.perform(post("/payments/webhook/payrexx").contentType(MediaType.APPLICATION_JSON).content(json));
	}

	private ResultActions notifyGateway(String ref) throws Exception {
		return webhook("""
				{"transaction":{"id":77,"status":"confirmed","invoice":{"paymentRequestId":%s}}}""".formatted(ref));
	}

	private ResultActions guestOrder(String key) throws Exception {
		return mvc.perform(get("/guest/orders/" + key));
	}

	private long stock(long itemId) {
		return jdbc.sql("SELECT stock_qty FROM menu_item WHERE id = ?").param(itemId).query(Long.class).single();
	}

	/** Scenario "Paid order is printed". */
	@Test
	void paidOrderIsSentPrintedAndCounted() throws Exception {
		features("feature_inventory = TRUE");
		jdbc.sql("UPDATE menu_item SET stock_tracked = TRUE, stock_qty = 10 WHERE id = ?").param(beer).update();
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 2, margherita, 1));
		long id = orderIdOf(key);
		clock.advance(Duration.ofMinutes(3));

		payments.capture(payments.lastRef());
		notifyGateway(payments.lastRef()).andExpect(status().isOk());

		assertThat(orderStatus(id)).isEqualTo("sent");
		assertThat(jdbc.sql("SELECT sent_at = ? FROM orders WHERE id = ?")
			.params(java.sql.Timestamp.from(clock.instant()), id)
			.query(Boolean.class)
			.single()).isTrue();
		assertThat(printing.sent).hasSize(1);
		assertThat(printing.sent.getFirst().order().guestName()).isEqualTo("Mia");
		assertThat(printing.sent.getFirst().lines()).hasSize(2);
		assertThat(stock(beer)).isEqualTo(8);
		assertThat(jdbc.sql("SELECT count(*) FROM stock_reservation").query(Long.class).single()).isZero();
		assertThat(jdbc.sql("SELECT status FROM payment").query(String.class).single()).isEqualTo("captured");
		// Now listed in the history (spec self-ordering, "Paid order is sent").
		assertThat(jdbc.sql("SELECT count(*) FROM stock_movement WHERE staff_id IS NULL AND delta = -2")
			.query(Long.class)
			.single()).isOne();
	}

	/** Scenario "Item deactivated during payment". */
	@Test
	void itemDeactivatedDuringPaymentIsStillSent() throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", margherita, 1));
		jdbc.sql("UPDATE menu_item SET active = FALSE WHERE id = ?").param(margherita).update();
		features("feature_self_ordering = FALSE");

		payments.capture(payments.lastRef());
		notifyGateway(payments.lastRef());

		assertThat(orderStatus(orderIdOf(key))).isEqualTo("sent");
		assertThat(printing.sent).hasSize(1);
	}

	/** Scenario "Late capture". */
	@Test
	void lateCaptureAfterExpiryIsStillSent() throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 1));
		long id = orderIdOf(key);
		clock.advance(Duration.ofMinutes(16));
		jobs.reconcileAndExpire();
		assertThat(orderStatus(id)).isEqualTo("expired");

		payments.capture(payments.lastRef());
		notifyGateway(payments.lastRef());

		assertThat(orderStatus(id)).isEqualTo("sent");
		assertThat(printing.sent).hasSize(1);
	}

	/** Scenario "Wrong amount". */
	@Test
	void wrongAmountIsNotSent() throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 1));

		payments.capture(payments.lastRef(), 100);
		notifyGateway(payments.lastRef());

		assertThat(orderStatus(orderIdOf(key))).isEqualTo("pending_payment");
		assertThat(printing.sent).isEmpty();
	}

	/** Scenario "Notification repeated". */
	@Test
	void repeatedNotificationPrintsOnce() throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 1));
		payments.capture(payments.lastRef());

		notifyGateway(payments.lastRef());
		notifyGateway(payments.lastRef());
		guestOrder(key).andExpect(jsonPath("$.status").value("sent"));
		jobs.reconcileAndExpire();

		assertThat(printing.sent).hasSize(1);
	}

	/** Scenario "Forged notification". */
	@Test
	void forgedNotificationChangesNothing() throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 1));
		long id = orderIdOf(key);

		notifyGateway(payments.lastRef()).andExpect(status().isOk());
		notifyGateway("999999").andExpect(status().isOk());
		webhook("""
				{"transaction":{"status":"confirmed","referenceId":"%d","invoice":{"referenceId":"%d"}}}"""
			.formatted(id, id)).andExpect(status().isOk());
		webhook("not json").andExpect(status().isOk());
		mvc.perform(post("/payments/webhook/payrexx").contentType(MediaType.APPLICATION_FORM_URLENCODED)
			.param("transaction[status]", "confirmed")
			.param("transaction[invoice][referenceId]", Long.toString(id))).andExpect(status().isOk());

		assertThat(orderStatus(id)).isEqualTo("pending_payment");
		assertThat(printing.sent).isEmpty();
	}

	@Test
	void formNotificationWithReferenceIdConfirmsTheStoredPayment() throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 1));
		long id = orderIdOf(key);
		payments.capture(payments.lastRef());

		mvc.perform(post("/payments/webhook/payrexx").contentType(MediaType.APPLICATION_FORM_URLENCODED)
			.param("transaction[status]", "confirmed")
			.param("transaction[invoice][referenceId]", Long.toString(id))).andExpect(status().isOk());

		assertThat(orderStatus(id)).isEqualTo("sent");
	}

	/** Scenario "Guest returns before the notification", with the confirmation payload. */
	@Test
	void guestReturnsBeforeTheNotification() throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 2, margherita, 1));
		long id = orderIdOf(key);
		guestOrder(key).andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("pending_payment"))
			.andExpect(jsonPath("$.paymentUrl").value("https://pay.example/?payment=" + payments.lastRef()));
		clock.advance(Duration.ofMinutes(1));

		payments.capture(payments.lastRef());

		guestOrder(key).andExpect(status().isOk())
			.andExpect(jsonPath("$.orderNumber").value(id))
			.andExpect(jsonPath("$.status").value("sent"))
			.andExpect(jsonPath("$.guestName").value("Mia"))
			.andExpect(jsonPath("$.time").value(clock.instant().toString()))
			.andExpect(jsonPath("$.tableNumber").value("12"))
			.andExpect(jsonPath("$.counter").value(false))
			.andExpect(jsonPath("$.lines[*].name", contains("Beer", "Margherita")))
			.andExpect(jsonPath("$.lines[0].qty").value(2))
			.andExpect(jsonPath("$.lines[0].total").value("12.00"))
			.andExpect(jsonPath("$.total").value("30.50"))
			.andExpect(jsonPath("$.currency").value("CHF"))
			.andExpect(jsonPath("$.paymentUrl").isEmpty());
		assertThat(printing.sent).hasSize(1);
	}

	@Test
	void pollingAsksTheProviderAtMostEveryFewSeconds() throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 1));

		guestOrder(key);
		guestOrder(key);
		clock.advance(Duration.ofSeconds(6));
		guestOrder(key);

		assertThat(payments.fetched).hasSize(2);
	}

	/** Scenario "Payment cancelled": the guest can pay again with the same last pieces. */
	@Test
	void cancelledPaymentReleasesTheStockAtOnce() throws Exception {
		features("feature_inventory = TRUE");
		jdbc.sql("UPDATE menu_item SET stock_tracked = TRUE, stock_qty = 2 WHERE id = ?").param(beer).update();
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 2));
		String firstRef = payments.lastRef();

		payments.cancel(firstRef);
		guestOrder(key).andExpect(jsonPath("$.status").value("expired"));

		submit(submitBody(TABLE_TOKEN, "Mia", beer, 2)).andExpect(status().isCreated());
		// A capture of the cancelled payment would still be accepted (late capture).
		payments.capture(firstRef);
		notifyGateway(firstRef);
		assertThat(orderStatus(orderIdOf(key))).isEqualTo("sent");
	}

	/** Scenario "Guessing order numbers". */
	@Test
	void guessingOrderNumbersFindsNothing() throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 1));
		long id = orderIdOf(key);

		guestOrder(Long.toString(id)).andExpect(status().isNotFound());
		guestOrder("x".repeat(22)).andExpect(status().isNotFound());
		guestOrder(key).andExpect(status().isOk());
	}

	/** Scenario "Guest never pays". */
	@Test
	void guestNeverPays() throws Exception {
		features("feature_inventory = TRUE");
		jdbc.sql("UPDATE menu_item SET stock_tracked = TRUE, stock_qty = 2 WHERE id = ?").param(beer).update();
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 2));
		long id = orderIdOf(key);
		clock.advance(Duration.ofMinutes(14));
		jobs.reconcileAndExpire();
		assertThat(orderStatus(id)).isEqualTo("pending_payment");

		clock.advance(Duration.ofMinutes(2));
		jobs.reconcileAndExpire();

		assertThat(orderStatus(id)).isEqualTo("expired");
		assertThat(jdbc.sql("SELECT count(*) FROM stock_reservation").query(Long.class).single()).isZero();
		assertThat(stock(beer)).isEqualTo(2);
		assertThat(printing.sent).isEmpty();
		guestOrder(key).andExpect(jsonPath("$.status").value("expired")).andExpect(jsonPath("$.paymentUrl").isEmpty());
	}

	/** Reconciliation prints a paid order whose notification never arrived (design D4). */
	@Test
	void reconciliationPrintsAPaidOrderWithoutNotification() throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 1));
		payments.capture(payments.lastRef());
		clock.advance(Duration.ofMinutes(1));
		jobs.reconcileAndExpire();
		assertThat(orderStatus(orderIdOf(key))).isEqualTo("pending_payment");

		clock.advance(Duration.ofMinutes(2));
		jobs.reconcileAndExpire();

		assertThat(orderStatus(orderIdOf(key))).isEqualTo("sent");
		assertThat(printing.sent).hasSize(1);
	}

	@Test
	void providerOutageDuringReconciliationChangesNothing() throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 1));
		payments.capture(payments.lastRef());
		payments.unavailable = true;
		clock.advance(Duration.ofMinutes(3));

		jobs.reconcileAndExpire();
		guestOrder(key).andExpect(jsonPath("$.status").value("pending_payment"));

		payments.unavailable = false;
		jobs.reconcileAndExpire();
		assertThat(orderStatus(orderIdOf(key))).isEqualTo("sent");
	}

	/** Scenario "Old guest order". */
	@Test
	void guestNamesAreRemovedAfter90Days() throws Exception {
		String paid = submitted(submitBody(TABLE_TOKEN, "Mia", beer, 1));
		payments.capture(payments.lastRef());
		notifyGateway(payments.lastRef());
		String unpaid = submitted(submitBody(TABLE_TOKEN, "Tom", beer, 1));
		clock.advance(Duration.ofDays(89));
		jobs.reconcileAndExpire();
		jobs.removeOldGuestNames();
		String recent = submitted(submitBody(TABLE_TOKEN, "Lea", beer, 1));
		assertThat(guestName(paid)).isEqualTo("Mia");

		clock.advance(Duration.ofDays(2));
		jobs.removeOldGuestNames();

		assertThat(guestName(paid)).isNull();
		assertThat(guestName(unpaid)).isNull();
		assertThat(guestName(recent)).isEqualTo("Lea");
		assertThat(orderStatus(orderIdOf(paid))).isEqualTo("sent");
	}

	private String guestName(String key) {
		return jdbc.sql("SELECT guest_name FROM orders WHERE guest_key = ?").param(key).query(String.class).list().getFirst();
	}

}
