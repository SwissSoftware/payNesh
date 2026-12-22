package ch.paynesh.pos.inventory;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.Arrays;
import java.util.EnumSet;
import java.util.stream.Collectors;

import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

import com.jayway.jsonpath.JsonPath;

import ch.paynesh.pos.menu.MenuRepository;
import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.support.IntegrationTest;

/**
 * An event with tables, inventory on, an admin "boss", a waiter "anna", and the items "Cola", "Tiramisu", "Fanta"
 * (untracked so far), and "Margherita" (change add-optional-inventory).
 */
abstract class InventoryTestSupport extends IntegrationTest {

	@Autowired
	protected MenuRepository menu;

	protected String boss;

	protected String anna;

	protected long cola;

	protected long tiramisu;

	protected long fanta;

	protected long margherita;

	@BeforeEach
	void setUpInventory() throws Exception {
		boss = adminToken();
		anna = waiterToken();
		long drinks = menu.insertCategory("Drinks");
		long food = menu.insertCategory("Food");
		cola = menu.insertItem(drinks, "Cola", 450, null, true, null, 81);
		fanta = menu.insertItem(drinks, "Fanta", 450, null, true, null, 81);
		tiramisu = menu.insertItem(food, "Tiramisu", 900, null, true, null, 81);
		margherita = menu.insertItem(food, "Margherita", 1800, null, true, null, 81);
		inventory(true);
	}

	protected void inventory(boolean on) {
		var features = EnumSet.of(Feature.TABLES, Feature.STATIONS);
		if (on) {
			features.add(Feature.INVENTORY);
		}
		settingsService.updateFeatures(features);
	}

	protected ResultActions as(String token, MockHttpServletRequestBuilder request) throws Exception {
		return mvc.perform(request.header(HttpHeaders.AUTHORIZATION, bearer(token)));
	}

	protected ResultActions postJson(String token, String path, String body) throws Exception {
		return as(token, post(path).contentType(MediaType.APPLICATION_JSON).content(body));
	}

	/** Turns tracking on with a starting stock and an optional minimum. */
	protected void track(long item, int stock, Integer min) throws Exception {
		as(boss, put("/admin/inventory/items/" + item + "/tracking").contentType(MediaType.APPLICATION_JSON)
			.content(json("tracked", true, "stock", stock, "minStock", min))).andExpect(status().isOk());
	}

	protected ResultActions receipt(long item, Object qty, String note) throws Exception {
		return postJson(boss, "/admin/inventory/items/" + item + "/receipts", json("qty", qty, "note", note));
	}

	protected static String line(long itemId, int qty) {
		return json("menuItemId", itemId, "qty", qty);
	}

	protected ResultActions send(String token, String... lines) throws Exception {
		return postJson(token, "/orders", "{\"tableLabel\":\"12\",\"lines\":["
				+ Arrays.stream(lines).collect(Collectors.joining(",")) + "]}");
	}

	protected long sendOrder(String... lines) throws Exception {
		String body = send(anna, lines).andExpect(status().isCreated()).andReturn().getResponse().getContentAsString();
		return ((Number) JsonPath.read(body, "$.id")).longValue();
	}

	protected long lineId(long orderId, String name) {
		return jdbc.sql("SELECT id FROM order_line WHERE order_id = ? AND name_snapshot = ?")
			.params(orderId, name)
			.query(Long.class)
			.single();
	}

	protected Integer stock(long item) {
		return jdbc.sql("SELECT stock_qty FROM menu_item WHERE id = ?")
			.param(item)
			.query((rs, n) -> rs.getObject(1, Integer.class))
			.list()
			.getFirst();
	}

	/** "kind:delta:stockAfter" of the item's journal entries, oldest first. */
	protected java.util.List<String> journal(long item) {
		return jdbc.sql("""
				SELECT kind || ':' || delta || ':' || stock_after FROM stock_movement WHERE menu_item_id = ?
				ORDER BY id""").param(item).query(String.class).list();
	}

	protected long movementCount() {
		return jdbc.sql("SELECT count(*) FROM stock_movement").query(Long.class).single();
	}

}
