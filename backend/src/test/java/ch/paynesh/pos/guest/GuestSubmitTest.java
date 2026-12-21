package ch.paynesh.pos.guest;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;

import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

import com.jayway.jsonpath.JsonPath;

import ch.paynesh.pos.payment.PaymentProvider.PaymentMethod;

/**
 * Spec self-ordering, "Order waiting for payment", "Self-ordering availability", "Guest ordering page"; spec
 * online-payment, "Payment session"; change self-ordering, task 4.3. Runs like a hosted installation, which contacts no
 * printer address.
 */
@TestPropertySource(properties = "pos.printing.direct=false")
class GuestSubmitTest extends GuestTestSupport {

	@Test
	void submitSavesAnOrderWaitingForPaymentAndCreatesThePayment() throws Exception {
		String body = submit(submitBody(TABLE_TOKEN, " Mia ", beer, 1, margherita, 2)).andExpect(status().isCreated())
			.andExpect(jsonPath("$.paymentUrl").value("https://pay.example/?payment=" + payments.lastRef()))
			.andReturn()
			.getResponse()
			.getContentAsString();
		String guestKey = JsonPath.read(body, "$.guestKey");
		long id = orderIdOf(guestKey);

		assertThat(guestKey).hasSize(22).matches("[A-Za-z0-9_-]+");
		assertThat(jdbc.sql("""
				SELECT status || ':' || source || ':' || table_label || ':' || guest_name || ':'
				    || (sent_by IS NULL) || ':' || (sent_at IS NULL) || ':' || (expires_at - created_at)
				FROM orders WHERE id = ?""").param(id).query(String.class).single())
			.isEqualTo("pending_payment:guest:12:Mia:true:true:00:15:00");
		var request = payments.created.getFirst();
		assertThat(request.amountRappen()).isEqualTo(600 + 2 * 1850);
		assertThat(request.currency()).isEqualTo("CHF");
		assertThat(request.methods()).containsExactlyInAnyOrder(PaymentMethod.CARD, PaymentMethod.TWINT);
		assertThat(request.validity()).isEqualTo(Duration.ofMinutes(15));
		assertThat(request.referenceId()).isEqualTo(Long.toString(id));
		assertThat(request.redirects().success())
			.isEqualTo("http://localhost/order/?t=" + TABLE_TOKEN + "&o=" + guestKey + "&r=success");
		assertThat(request.redirects().cancel()).endsWith("&r=cancel");
		assertThat(jdbc.sql("SELECT provider || ':' || provider_ref || ':' || status || ':' || amount_rappen FROM payment")
			.query(String.class)
			.single()).isEqualTo("payrexx:" + payments.lastRef() + ":open:4300");
		// Not printed, not in the history (spec self-ordering, "Order waiting for payment").
		assertThat(printing.sent).isEmpty();
	}

	/** Scenario "Euro business". */
	@Test
	void euroInstallationsOfferOnlyCards() throws Exception {
		features("currency = 'EUR'");

		submit(submitBody(TABLE_TOKEN, "Mia", beer, 1)).andExpect(status().isCreated());

		assertThat(payments.created.getFirst().methods()).containsExactly(PaymentMethod.CARD);
		assertThat(payments.created.getFirst().currency()).isEqualTo("EUR");
	}

	/** Scenario "Inactive item at submit". */
	@Test
	void inactiveItemAtSubmitIsRejected() throws Exception {
		long tiramisu = menu.insertItem(food, "Tiramisu", 900, null, false, null, 81);

		submit(submitBody(TABLE_TOKEN, "Mia", beer, 1, tiramisu, 1)).andExpect(status().isConflict())
			.andExpect(jsonPath("$.inactiveMenuItemIds[0]").value(tiramisu))
			.andExpect(jsonPath("$.detail").value(org.hamcrest.Matchers.containsString("Tiramisu")));

		assertThat(orderCount()).isZero();
		assertThat(payments.created).isEmpty();
	}

	/** Scenario "Same submit twice". */
	@Test
	void sameSubmitTwiceSavesOneOrder() throws Exception {
		String body = submitBody(TABLE_TOKEN, "Mia", beer, 1);

		String first = submit(body, "k-1").andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
		String second = submit(body, "k-1").andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();

		assertThat(second).isEqualTo(first);
		assertThat(orderCount()).isOne();
		assertThat(payments.created).hasSize(1);
	}

	/** Scenario "Print bridge not running". */
	@Test
	void offlineKitchenPrinterRejectsTheSubmit() throws Exception {
		long kitchen = usbPrinter("Kitchen", food);
		bridgePolled(kitchen);
		clock.advance(Duration.ofSeconds(20));

		submit(submitBody(TABLE_TOKEN, "Mia", margherita, 1)).andExpect(status().isConflict())
			.andExpect(jsonPath("$.state").value("not_available"))
			.andExpect(jsonPath("$.detail")
				.value("Self-ordering is currently not available, please order with the staff"));

		assertThat(orderCount()).isZero();
		assertThat(payments.created).isEmpty();
	}

	/** Scenario "Only the bar is needed". */
	@Test
	void onlyTheBarIsNeeded() throws Exception {
		usbPrinter("Kitchen", food);
		long bar = usbPrinter("Bar", drinks);
		bridgePolled(bar);

		submit(submitBody(TABLE_TOKEN, "Mia", beer, 2)).andExpect(status().isCreated());
	}

	@Test
	void networkPrintersCountAsOfflineOnHostedInstallations() throws Exception {
		long bar = printerRepository.insert(new ch.paynesh.pos.printing.PrinterRepository.Fields("Bar", "10.0.0.5",
				"local_printer", true, false, true, ch.paynesh.pos.printing.Printer.Connection.EPOS, null,
				ch.paynesh.pos.printing.Printer.PaperWidth.MM80, null));
		printerRepository.setCategories(bar, java.util.List.of(drinks));

		submit(submitBody(TABLE_TOKEN, "Mia", beer, 1)).andExpect(status().isConflict());
	}

	/** Scenario "No provider configured". */
	@Test
	void noProviderConfigured() throws Exception {
		features("payment_secret = NULL, payment_instance = NULL, payment_provider = NULL");

		submit(submitBody(TABLE_TOKEN, "Mia", beer, 1)).andExpect(status().isConflict())
			.andExpect(jsonPath("$.state").value("not_available"));

		assertThat(orderCount()).isZero();
	}

	@Test
	void providerFailureExpiresTheOrderAndReleasesTheStock() throws Exception {
		features("feature_inventory = TRUE");
		jdbc.sql("UPDATE menu_item SET stock_tracked = TRUE, stock_qty = 5 WHERE id = ?").param(beer).update();
		payments.unavailable = true;

		submit(submitBody(TABLE_TOKEN, "Mia", beer, 2)).andExpect(status().isConflict())
			.andExpect(jsonPath("$.state").value("not_available"));

		assertThat(jdbc.sql("SELECT status FROM orders").query(String.class).single()).isEqualTo("expired");
		assertThat(jdbc.sql("SELECT count(*) FROM stock_reservation").query(Long.class).single()).isZero();
	}

	/** Scenario "Reserve on submit" through the endpoint, and a sold-out item rejected. */
	@Test
	void submitReservesStockAndRejectsShortItems() throws Exception {
		features("feature_inventory = TRUE");
		jdbc.sql("UPDATE menu_item SET stock_tracked = TRUE, stock_qty = 3 WHERE id = ?").param(beer).update();

		submit(submitBody(TABLE_TOKEN, "Mia", beer, 3)).andExpect(status().isCreated());
		assertThat(jdbc.sql("SELECT qty FROM stock_reservation").query(Integer.class).single()).isEqualTo(3);
		assertThat(jdbc.sql("SELECT stock_qty FROM menu_item WHERE id = ?").param(beer).query(Integer.class).single())
			.isEqualTo(3);

		submit(submitBody(TABLE_TOKEN, "Tom", beer, 1)).andExpect(status().isConflict())
			.andExpect(jsonPath("$.insufficientStock[0].available").value(0));
	}

	/** Scenario "Guest name required". */
	@Test
	void guestNameIsRequired() throws Exception {
		submit(submitBody(TABLE_TOKEN, "  ", beer, 2)).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.errors.guestName").value("Enter your name"));
		submit(submitBody(TABLE_TOKEN, null, beer, 2)).andExpect(status().isBadRequest());
		submit(submitBody(TABLE_TOKEN, "x".repeat(41), beer, 2)).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.errors.guestName").exists());

		assertThat(orderCount()).isZero();
	}

	@Test
	void businessQrCodeWhileTablesAreOnCannotSubmit() throws Exception {
		submit(submitBody(BUSINESS_TOKEN, "Mia", beer, 1)).andExpect(status().isConflict())
			.andExpect(jsonPath("$.state").value("scan_table_code"));
	}

	/** Scenario "Café without tables": saved without table label. */
	@Test
	void counterOrderHasNoTableLabel() throws Exception {
		features("feature_tables = FALSE, feature_stations = FALSE");

		String key = submitted(submitBody(BUSINESS_TOKEN, "Tom", beer, 2));

		assertThat(jdbc.sql("SELECT coalesce(table_label, '-') FROM orders WHERE id = ?").param(orderIdOf(key))
			.query(String.class)
			.single()).isEqualTo("-");
	}

}
