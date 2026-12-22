package ch.paynesh.pos.inventory;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;

import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

/** The admin inventory API (spec inventory; change add-optional-inventory, tasks 2.2 and 2.3). */
class InventoryApiTest extends InventoryTestSupport {

	/** Scenario "Inventory request with inventory off". */
	@Test
	void inventoryRequestWithInventoryOff() throws Exception {
		track(cola, 4, null);
		inventory(false);

		receipt(cola, 24, null).andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("feature_disabled"))
			.andExpect(jsonPath("$.feature").value("inventory"))
			.andExpect(jsonPath("$.detail").value("Inventory is switched off"));
		as(boss, get("/admin/inventory/items")).andExpect(status().isConflict());
		assertThat(stock(cola)).isEqualTo(4);
	}

	/** Scenario "Inventory on again": tracking, stock, minimum, and journal are as before. */
	@Test
	void inventoryOnAgainKeepsEverything() throws Exception {
		track(cola, 4, 2);
		inventory(false);
		inventory(true);

		as(boss, get("/admin/inventory/items")).andExpect(status().isOk())
			.andExpect(jsonPath("$.categories[0].items[0].name").value("Cola"))
			.andExpect(jsonPath("$.categories[0].items[0].tracked").value(true))
			.andExpect(jsonPath("$.categories[0].items[0].stock").value(4))
			.andExpect(jsonPath("$.categories[0].items[0].minStock").value(2));
		assertThat(journal(cola)).containsExactly("start:4:4");
	}

	/** Scenario "Waiter has no inventory". */
	@Test
	void waiterHasNoInventory() throws Exception {
		as(anna, get("/admin/inventory/items")).andExpect(status().isForbidden());
		postJson(anna, "/admin/inventory/items/" + cola + "/receipts", json("qty", 5)).andExpect(status().isForbidden());
	}

	/** Scenario "Open the inventory": by category, untracked items without stock. */
	@Test
	void openTheInventory() throws Exception {
		track(cola, 24, 6);

		as(boss, get("/admin/inventory/items")).andExpect(status().isOk())
			.andExpect(jsonPath("$.categories[*].name", contains("Drinks", "Food")))
			.andExpect(jsonPath("$.categories[0].items[*].name", contains("Cola", "Fanta")))
			.andExpect(jsonPath("$.categories[0].items[0].stock").value(24))
			.andExpect(jsonPath("$.categories[0].items[0].low").value(false))
			.andExpect(jsonPath("$.categories[0].items[1].tracked").value(false))
			.andExpect(jsonPath("$.categories[0].items[1].stock").doesNotExist())
			.andExpect(jsonPath("$.lowCount").value(0));
	}

	/** Scenario "Invalid stock rejected" through the API, where 2.5 must not be rounded. */
	@Test
	void fractionalStockIsRejected() throws Exception {
		as(boss, put("/admin/inventory/items/" + cola + "/tracking").contentType(MediaType.APPLICATION_JSON)
			.content("{\"tracked\":true,\"stock\":2.5}"))
			.andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.errors.stock").value("Enter a whole number from 0 to 99 999"));
		assertThat(stock(cola)).isNull();
	}

	/** Changing the minimum of a tracked item keeps its stock and writes no entry; tracking off hides the stock. */
	@Test
	void minimumChangeAndTrackingOff() throws Exception {
		track(cola, 10, null);
		as(boss, put("/admin/inventory/items/" + cola + "/tracking").contentType(MediaType.APPLICATION_JSON)
			.content(json("tracked", true, "minStock", 12)))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.stock").value(10))
			.andExpect(jsonPath("$.low").value(true));
		as(boss, put("/admin/inventory/items/" + cola + "/tracking").contentType(MediaType.APPLICATION_JSON)
			.content(json("tracked", false)))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.tracked").value(false))
			.andExpect(jsonPath("$.stock").doesNotExist());
		assertThat(journal(cola)).containsExactly("start:10:10");
	}

	/** Scenario "Journal of one item": newest first, with kind, change, stock, person, and note or order. */
	@Test
	void journalOfOneItem() throws Exception {
		track(cola, 10, null);
		track(fanta, 5, null);
		clock.advance(Duration.ofMinutes(1));
		long order = sendOrder(line(cola, 3));
		clock.advance(Duration.ofMinutes(1));
		receipt(cola, 24, "Delivery").andExpect(status().isCreated()).andExpect(jsonPath("$.stock").value(31));

		as(boss, get("/admin/inventory/movements").param("itemId", String.valueOf(cola))).andExpect(status().isOk())
			.andExpect(jsonPath("$.movements", hasSize(3)))
			.andExpect(jsonPath("$.movements[*].kind", contains("receipt", "sale", "start")))
			.andExpect(jsonPath("$.movements[*].delta", contains(24, -3, 10)))
			.andExpect(jsonPath("$.movements[*].stockAfter", contains(31, 7, 10)))
			.andExpect(jsonPath("$.movements[0].note").value("Delivery"))
			.andExpect(jsonPath("$.movements[0].staffName").value("boss Display"))
			.andExpect(jsonPath("$.movements[1].orderId").value(order))
			.andExpect(jsonPath("$.movements[1].staffName").value("anna Display"));
		as(boss, get("/admin/inventory/movements")).andExpect(jsonPath("$.movements", hasSize(4)));
		as(boss, get("/admin/inventory/movements").param("from", "2020-01-01").param("to", "2020-01-31"))
			.andExpect(jsonPath("$.movements", hasSize(0)));
	}

	/** Scenario "Stock reaches the minimum". */
	@Test
	void stockReachesTheMinimum() throws Exception {
		track(cola, 8, 6);
		sendOrder(line(cola, 2));

		as(boss, get("/admin/inventory/items")).andExpect(jsonPath("$.categories[0].items[0].stock").value(6))
			.andExpect(jsonPath("$.categories[0].items[0].low").value(true))
			.andExpect(jsonPath("$.lowCount").value(1));
	}

	/** Scenario "Receipt clears the warning". */
	@Test
	void receiptClearsTheWarning() throws Exception {
		track(cola, 6, 6);
		as(boss, get("/admin/inventory/items")).andExpect(jsonPath("$.categories[0].items[0].low").value(true));

		receipt(cola, 24, null).andExpect(status().isCreated()).andExpect(jsonPath("$.low").value(false));
		as(boss, get("/admin/inventory/items")).andExpect(jsonPath("$.lowCount").value(0));
	}

	/** Scenario "Renamed item": earlier entries keep the old name (task 2.3). */
	@Test
	void renamedItem() throws Exception {
		track(cola, 10, null);
		sendOrder(line(cola, 1));

		as(boss, put("/admin/items/" + cola).contentType(MediaType.APPLICATION_JSON)
			.content(json("categoryId", menu.findItem(cola).orElseThrow().categoryId(), "name", "Coca-Cola", "price",
					"4.50")))
			.andExpect(status().isOk());
		receipt(cola, 5, null).andExpect(status().isCreated());

		as(boss, get("/admin/inventory/movements").param("itemId", String.valueOf(cola)))
			.andExpect(jsonPath("$.movements[*].itemName", contains("Coca-Cola", "Cola", "Cola")));
	}

	/** Scenario "Deleted item": a never-ordered item with a receipt can be deleted, its entries stay (task 2.3). */
	@Test
	void deletedItem() throws Exception {
		track(fanta, 2, null);
		receipt(fanta, 6, null).andExpect(status().isCreated());

		as(boss, delete("/admin/items/" + fanta)).andExpect(status().is2xxSuccessful());

		assertThat(menu.findItem(fanta)).isEmpty();
		as(boss, get("/admin/inventory/movements")).andExpect(jsonPath("$.movements", hasSize(2)))
			.andExpect(jsonPath("$.movements[*].itemName", contains("Fanta", "Fanta")))
			.andExpect(jsonPath("$.movements[0].menuItemId").doesNotExist());
	}

}
