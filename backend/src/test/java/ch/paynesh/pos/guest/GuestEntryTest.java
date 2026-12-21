package ch.paynesh.pos.guest;

import static org.hamcrest.Matchers.aMapWithSize;
import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

/**
 * Spec self-ordering, "Order from a table QR code", "Order for pickup at the counter", "Guest ordering page" (scenario
 * "Feature off"), and "Public endpoints are limited"; change self-ordering, task 4.2.
 */
class GuestEntryTest extends GuestTestSupport {

	/** Scenario "Table preselected". */
	@Test
	void tableQrCodeShowsTheTable() throws Exception {
		entry(TABLE_TOKEN).andExpect(status().isOk())
			.andExpect(jsonPath("$", aMapWithSize(8)))
			.andExpect(jsonPath("$.state").value("ok"))
			.andExpect(jsonPath("$.businessName").value("Sonne"))
			.andExpect(jsonPath("$.language").value("en"))
			.andExpect(jsonPath("$.currency").value("CHF"))
			.andExpect(jsonPath("$.tables").value(true))
			.andExpect(jsonPath("$.table.number").value("12"))
			.andExpect(jsonPath("$.table.name").value("Terrace window"))
			.andExpect(jsonPath("$.counter").value(false));
	}

	/** Scenario "Old QR code after regeneration". */
	@Test
	void oldQrCodeAfterRegenerationIsInvalid() throws Exception {
		jdbc.sql("UPDATE dining_table SET qr_token = 'newtok' WHERE id = ?").param(table12).update();

		entry(TABLE_TOKEN).andExpect(jsonPath("$.state").value("invalid_code")).andExpect(jsonPath("$.table").isEmpty());
		guestMenu(TABLE_TOKEN).andExpect(status().isConflict())
			.andExpect(jsonPath("$.detail").value("This QR code is no longer valid, please order with the staff"));
		entry("newtok").andExpect(jsonPath("$.state").value("ok"));
	}

	@Test
	void deactivatedTableAllowsNoOrders() throws Exception {
		jdbc.sql("UPDATE dining_table SET active = FALSE WHERE id = ?").param(table12).update();

		entry(TABLE_TOKEN).andExpect(jsonPath("$.state").value("invalid_code"));
	}

	/** Scenario "Business QR code while tables are on". */
	@Test
	void businessQrCodeWhileTablesAreOnAsksForTheTableCode() throws Exception {
		entry(BUSINESS_TOKEN).andExpect(jsonPath("$.state").value("scan_table_code"));
		guestMenu(BUSINESS_TOKEN).andExpect(status().isConflict())
			.andExpect(jsonPath("$.state").value("scan_table_code"))
			.andExpect(jsonPath("$.detail").value("Please scan the QR code on your table"));
	}

	/** Scenarios "Table QR code while tables are off" and "Café without tables". */
	@Test
	void withoutTablesOnlyTheBusinessQrCodeAllowsOrdering() throws Exception {
		features("feature_tables = FALSE, feature_stations = FALSE");

		entry(TABLE_TOKEN).andExpect(jsonPath("$.state").value("order_with_staff"));
		guestMenu(TABLE_TOKEN).andExpect(status().isConflict());
		entry(BUSINESS_TOKEN).andExpect(jsonPath("$.state").value("ok"))
			.andExpect(jsonPath("$.counter").value(true))
			.andExpect(jsonPath("$.tables").value(false))
			.andExpect(jsonPath("$.table").isEmpty());
		guestMenu(BUSINESS_TOKEN).andExpect(status().isOk());
	}

	/** Scenario "Feature off". */
	@Test
	void featureOffShowsNotAvailableAndNoMenu() throws Exception {
		features("feature_self_ordering = FALSE");

		entry(TABLE_TOKEN).andExpect(jsonPath("$.state").value("not_available"));
		guestMenu(TABLE_TOKEN).andExpect(status().isConflict())
			.andExpect(jsonPath("$.detail")
				.value("Self-ordering is currently not available, please order with the staff"))
			.andExpect(jsonPath("$.categories").doesNotExist());
	}

	/** Scenario "No provider configured" for the entry. */
	@Test
	void withoutProviderSelfOrderingIsNotAvailable() throws Exception {
		features("payment_secret = NULL");

		entry(TABLE_TOKEN).andExpect(jsonPath("$.state").value("not_available"));
	}

	@Test
	void menuShowsActiveItemsWithPricesImagesAndSoldOutMarksOnly() throws Exception {
		long tiramisu = menu.insertItem(food, "Tiramisu", 900, null, true, null, 81);
		menu.insertItem(food, "Old dish", 900, null, false, null, 81);
		menu.insertCategory("Empty");
		features("feature_inventory = TRUE");
		jdbc.sql("UPDATE menu_item SET stock_tracked = TRUE, stock_qty = 0 WHERE id = ?").param(tiramisu).update();

		guestMenu(TABLE_TOKEN).andExpect(status().isOk())
			.andExpect(jsonPath("$.categories[*].name", contains("Drinks", "Food")))
			.andExpect(jsonPath("$.categories[0].items", hasSize(1)))
			.andExpect(jsonPath("$.categories[0].items[0]", aMapWithSize(7)))
			.andExpect(jsonPath("$.categories[0].items[0].name").value("Beer"))
			.andExpect(jsonPath("$.categories[0].items[0].price").value("6.00"))
			.andExpect(jsonPath("$.categories[0].items[0].priceRappen").value(600))
			.andExpect(jsonPath("$.categories[1].items[*].name", contains("Margherita", "Tiramisu")))
			.andExpect(jsonPath("$.categories[1].items[1].soldOut").value(true))
			.andExpect(jsonPath("$.categories[1].items[0].soldOut").value(false));
	}

	/** Spec localization, "Messages to guests in the guest's language". */
	@Test
	void errorsFollowTheGuestLanguage() throws Exception {
		setLanguage(ch.paynesh.pos.settings.Language.DE);
		features("feature_self_ordering = FALSE");

		mvc.perform(get("/guest/menu").param("entry", TABLE_TOKEN).header("Accept-Language", "it-CH,it;q=0.9"))
			.andExpect(jsonPath("$.detail").value(
					"L'ordinazione autonoma non è disponibile al momento, si prega di ordinare presso il personale"));
		mvc.perform(get("/guest/menu").param("entry", TABLE_TOKEN))
			.andExpect(jsonPath("$.detail")
				.value("Selbstbestellung ist momentan nicht verfügbar, bitte bei unserem Personal bestellen"));
	}

}
