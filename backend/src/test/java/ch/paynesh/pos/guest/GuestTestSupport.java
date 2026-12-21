package ch.paynesh.pos.guest;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;

import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.web.servlet.ResultActions;

import ch.paynesh.pos.menu.MenuRepository;
import ch.paynesh.pos.printing.BridgePolls;
import ch.paynesh.pos.printing.Printer;
import ch.paynesh.pos.printing.PrinterRepository;
import ch.paynesh.pos.printing.PrinterStatusMonitor;
import ch.paynesh.pos.support.FakePaymentProvider;
import ch.paynesh.pos.support.IntegrationTest;
import ch.paynesh.pos.table.TableRepository;

/**
 * A restaurant with {@code tables} and {@code self-ordering} on, Payrexx credentials saved, table "12" ("Terrace
 * window") with the QR token {@code tok12}, and the business token {@code biztok} (change self-ordering).
 */
abstract class GuestTestSupport extends IntegrationTest {

	static final String TABLE_TOKEN = "tok12";

	static final String BUSINESS_TOKEN = "biztok";

	@Autowired
	protected MenuRepository menu;

	@Autowired
	protected TableRepository tables;

	@Autowired
	protected PrinterRepository printerRepository;

	@Autowired
	protected PrinterStatusMonitor printerStatus;

	protected long table12;

	protected long drinks;

	protected long food;

	protected long beer;

	protected long margherita;

	@BeforeEach
	void setUpGuests() {
		jdbc.sql("""
				UPDATE installation_settings SET feature_self_ordering = TRUE, business_name = 'Sonne',
				    payment_provider = 'payrexx', payment_instance = 'baeren', payment_secret = ?, guest_token = ?""")
			.params(FakePaymentProvider.GOOD_SECRET, BUSINESS_TOKEN)
			.update();
		settingsService.clearCache();
		table12 = tables.insert("12", "Terrace window", true, null);
		jdbc.sql("UPDATE dining_table SET qr_token = ? WHERE id = ?").params(TABLE_TOKEN, table12).update();
		drinks = menu.insertCategory("Drinks");
		food = menu.insertCategory("Food");
		beer = menu.insertItem(drinks, "Beer", 600, null, true, null, 81);
		margherita = menu.insertItem(food, "Margherita", 1850, null, true, null, 81);
	}

	/** A USB ticket printer for {@code categoryId}, printed through a print bridge. */
	protected long usbPrinter(String name, long categoryId) {
		long id = printerRepository.insert(new PrinterRepository.Fields(name, null, "", true, false, true,
				Printer.Connection.USB, null, Printer.PaperWidth.MM80,
				new Printer.UsbIdentity(14076, 32770, name)));
		printerRepository.setCategories(id, java.util.List.of(categoryId));
		return id;
	}

	/** The printer's bridge polls now and reports it ready. */
	protected void bridgePolled(long printerId) {
		BridgePolls.ready(printerStatus, printerId);
	}

	/** A submit body with lines of {@code itemId, qty} pairs. */
	protected static String submitBody(String entry, String name, long... itemQty) {
		var lines = new StringBuilder();
		for (int i = 0; i < itemQty.length; i += 2) {
			if (i > 0) {
				lines.append(',');
			}
			lines.append("{\"menuItemId\":").append(itemQty[i]).append(",\"qty\":").append(itemQty[i + 1]).append('}');
		}
		return "{\"entry\":\"" + entry + "\",\"guestName\":" + (name == null ? "null" : "\"" + name + "\"")
				+ ",\"lines\":[" + lines + "]}";
	}

	protected ResultActions submit(String body) throws Exception {
		return mvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/guest/orders")
			.contentType(org.springframework.http.MediaType.APPLICATION_JSON)
			.content(body));
	}

	protected ResultActions submit(String body, String idempotencyKey) throws Exception {
		return mvc.perform(org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post("/guest/orders")
			.contentType(org.springframework.http.MediaType.APPLICATION_JSON)
			.header("Idempotency-Key", idempotencyKey)
			.content(body));
	}

	/** Submits and returns the guest key. */
	protected String submitted(String body) throws Exception {
		String json = submit(body).andExpect(org.springframework.test.web.servlet.result.MockMvcResultMatchers.status()
			.isCreated()).andReturn().getResponse().getContentAsString();
		return com.jayway.jsonpath.JsonPath.read(json, "$.guestKey");
	}

	protected long orderIdOf(String guestKey) {
		return jdbc.sql("SELECT id FROM orders WHERE guest_key = ?").param(guestKey).query(Long.class).single();
	}

	protected String orderStatus(long orderId) {
		return jdbc.sql("SELECT status FROM orders WHERE id = ?").param(orderId).query(String.class).single();
	}

	protected long orderCount() {
		return jdbc.sql("SELECT count(*) FROM orders").query(Long.class).single();
	}

	protected void features(String set) {
		jdbc.sql("UPDATE installation_settings SET " + set).update();
		settingsService.clearCache();
	}

	protected ResultActions entry(String token) throws Exception {
		return mvc.perform(get("/guest/entry/" + token));
	}

	protected ResultActions guestMenu(String token) throws Exception {
		return mvc.perform(get("/guest/menu").param("entry", token));
	}

}
