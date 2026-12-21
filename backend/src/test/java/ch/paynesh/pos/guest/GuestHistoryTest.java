package ch.paynesh.pos.guest;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;

import org.hamcrest.Matchers;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.context.TestPropertySource;

import ch.paynesh.pos.printing.BridgePolls;
import ch.paynesh.pos.printing.PrinterState;

/**
 * Spec order-taking, "Guest orders in the order history"; spec self-ordering, "Paid but unprinted warning"; change
 * self-ordering, tasks 8.1 and 8.2.
 */
@TestPropertySource(properties = "pos.printing.direct=false")
class GuestHistoryTest extends GuestTestSupport {

	private long kitchen;

	private String paidOrder(String name) throws Exception {
		String key = submitted(submitBody(TABLE_TOKEN, name, margherita, 1));
		payments.capture(payments.lastRef());
		mvc.perform(post("/payments/webhook/payrexx").contentType(MediaType.APPLICATION_JSON)
			.content("{\"transaction\":{\"invoice\":{\"paymentRequestId\":" + payments.lastRef() + "}}}"));
		return key;
	}

	/** Scenario "Paid guest order listed", with the guest name in place of the waiter for older apps. */
	@Test
	void paidGuestOrderIsListedWithTheGuestName() throws Exception {
		kitchen = usbPrinter("Kitchen", food);
		bridgePolled(kitchen);
		long id = orderIdOf(paidOrder("Mia"));
		String waiter = waiterToken();

		mvc.perform(get("/orders").header("Authorization", bearer(waiter)))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$[0].id").value(id))
			.andExpect(jsonPath("$[0].source").value("guest"))
			.andExpect(jsonPath("$[0].guestName").value("Mia"))
			.andExpect(jsonPath("$[0].waiter").value("Mia"))
			.andExpect(jsonPath("$[0].tableLabel").value("12"))
			.andExpect(jsonPath("$[0].printStatus").value("pending"));
		mvc.perform(get("/orders/" + id).header("Authorization", bearer(waiter)))
			.andExpect(jsonPath("$.waiter").value("Mia"))
			.andExpect(jsonPath("$.source").value("guest"));
	}

	@Test
	void removedGuestNameLeavesAnEmptyWaiter() throws Exception {
		long id = orderIdOf(paidOrder("Mia"));
		jdbc.sql("UPDATE orders SET guest_name = NULL WHERE id = ?").param(id).update();

		mvc.perform(get("/orders").header("Authorization", bearer(waiterToken())))
			.andExpect(jsonPath("$[0].waiter").value(""))
			.andExpect(jsonPath("$[0].guestName").isEmpty());
	}

	/** Scenario "Kitchen printer out of paper". */
	@Test
	void unprintedGuestOrderAfterFiveMinutes() throws Exception {
		kitchen = usbPrinter("Kitchen", food);
		bridgePolled(kitchen);
		long id = orderIdOf(paidOrder("Mia"));
		BridgePolls.reported(printerStatus, kitchen, PrinterState.PAPER_END);
		String waiter = waiterToken();
		clock.advance(Duration.ofMinutes(4));
		BridgePolls.reported(printerStatus, kitchen, PrinterState.PAPER_END);
		mvc.perform(get("/orders/unprinted-guest").header("Authorization", bearer(waiter)))
			.andExpect(jsonPath("$", Matchers.hasSize(0)));

		clock.advance(Duration.ofMinutes(2));
		BridgePolls.reported(printerStatus, kitchen, PrinterState.PAPER_END);

		mvc.perform(get("/orders/unprinted-guest").header("Authorization", bearer(waiter)))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$[0].orderId").value(id))
			.andExpect(jsonPath("$[0].guestName").value("Mia"))
			.andExpect(jsonPath("$[0].tableLabel").value("12"))
			.andExpect(jsonPath("$[0].sentAt").exists())
			.andExpect(jsonPath("$[0].problems[0]").value("Kitchen: paper end"));

		jdbc.sql("UPDATE print_job SET status = 'printed' WHERE order_id = ?").param(id).update();
		mvc.perform(get("/orders/unprinted-guest").header("Authorization", bearer(waiter)))
			.andExpect(jsonPath("$", Matchers.hasSize(0)));
	}

	/** Scenario "Reprint a guest ticket": the stored content with the paid mark is printed again. */
	@Test
	void reprintKeepsThePaidMark() throws Exception {
		kitchen = usbPrinter("Kitchen", food);
		bridgePolled(kitchen);
		long id = orderIdOf(paidOrder("Mia"));
		long job = jdbc.sql("SELECT id FROM print_job WHERE order_id = ?").param(id).query(Long.class).single();
		jdbc.sql("UPDATE print_job SET status = 'failed', last_error = 'paper end' WHERE id = ?").param(job).update();

		mvc.perform(post("/orders/" + id + "/tickets/" + job + "/reprint").header("Authorization",
				bearer(waiterToken())))
			.andExpect(status().is2xxSuccessful());

		String content = jdbc.sql("SELECT content FROM print_job WHERE reprint_of = ?")
			.param(job)
			.query(String.class)
			.single();
		org.assertj.core.api.Assertions.assertThat(content).contains("SELFORDER PAID", "Mia", "REPRINT");
	}

	@Test
	void unprintedListNeedsLogin() throws Exception {
		mvc.perform(get("/orders/unprinted-guest")).andExpect(status().isUnauthorized());
	}

}
