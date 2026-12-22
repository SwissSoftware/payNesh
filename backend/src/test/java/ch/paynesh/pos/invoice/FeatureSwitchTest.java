package ch.paynesh.pos.invoice;

import static org.hamcrest.Matchers.contains;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.EnumSet;

import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.settings.Template;

/**
 * Features that follow invoices, customers, and the report, and data kept when features are switched off (change
 * configurable-business-features, spec business-features "Switching features with existing data", specs invoicing,
 * customer-management, sales-reporting).
 */
class FeatureSwitchTest extends InvoiceTestSupport {

	@Test
	void reportIsRejectedWhileSwitchedOff() throws Exception {
		settingsService.updateFeatures(EnumSet.of(Feature.CUSTOMERS, Feature.INVOICES));
		as(boss, get("/admin/reports/sales")).andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("feature_disabled"))
			.andExpect(jsonPath("$.feature").value("sales-report"))
			.andExpect(jsonPath("$.detail").value("Der Umsatzrapport ist ausgeschaltet"));
	}

	@Test
	void customersAreRejectedWhileSwitchedOff() throws Exception {
		settingsService.applyTemplate(Template.EVENT);
		as(staff, get("/customers")).andExpect(status().isConflict())
			.andExpect(jsonPath("$.detail").value("Kunden sind ausgeschaltet"));
	}

	/** Spec invoicing, "Issue an invoice", scenario "Order without customer" (change invoices-without-customer). */
	@Test
	void tableOrderWithoutCustomerIsInvoicedWithoutRecipient() throws Exception {
		settingsService.applyTemplate(Template.RESTAURANT);
		settingsService.updateDetails(details(false, null));
		long order = id(postJson(staff, "/orders", "{\"tableLabel\":\"12\",\"lines\":[" + line(tint, 1) + "]}")
			.andExpect(status().isCreated()));
		issue(staff, order).andExpect(status().isCreated())
			.andExpect(jsonPath("$.total").value("25.00"))
			.andExpect(jsonPath("$.customer").doesNotExist());
	}

	@Test
	void restaurantInvoicesATableOrderWithACustomer() throws Exception {
		settingsService.applyTemplate(Template.RESTAURANT);
		settingsService.updateDetails(details(false, null));
		long order = id(postJson(staff, "/orders",
				"{\"tableLabel\":\"12\",\"customerId\":" + laura + ",\"lines\":[" + line(facial, 1) + "]}")
			.andExpect(status().isCreated()));
		issue(staff, order).andExpect(status().isCreated()).andExpect(jsonPath("$.total").value("120.00"));
	}

	@Test
	void historyKeepsTablesAndCustomersAfterSwitchingThemOff() throws Exception {
		settingsService.applyTemplate(Template.RESTAURANT);
		postJson(staff, "/orders",
				"{\"tableLabel\":\"12\",\"customerId\":" + laura + ",\"lines\":[" + line(facial, 1) + "]}")
			.andExpect(status().isCreated());

		settingsService.applyTemplate(Template.COUNTER);

		as(staff, get("/orders")).andExpect(status().isOk())
			.andExpect(jsonPath("$[*].tableLabel", contains("12")))
			.andExpect(jsonPath("$[*].customerName", contains("Laura Meier")));
	}

	@Test
	void invoicesComeBackWithGaplessNumbersAfterSwitchingOffAndOn() throws Exception {
		long first = issued(confirm(laura, line(facial, 1)));
		String firstNumber = string(as(staff, get("/invoices/" + first)), "$.number");

		settingsService.applyTemplate(Template.EVENT);
		as(staff, get("/invoices")).andExpect(status().isConflict());

		settingsService.applyTemplate(Template.SALON);
		as(staff, get("/invoices")).andExpect(status().isOk())
			.andExpect(jsonPath("$[*].number", contains(firstNumber)));
		long second = issued(confirm(laura, line(tint, 1)));
		String secondNumber = string(as(staff, get("/invoices/" + second)), "$.number");
		org.assertj.core.api.Assertions.assertThat(seq(secondNumber)).isEqualTo(seq(firstNumber) + 1);
	}

	/** Spec business-features, "Feature set", scenario "Admin switches on inventory" (change add-optional-inventory). */
	@Test
	void adminSwitchesOnInventory() throws Exception {
		as(boss, put("/admin/settings/features").contentType(MediaType.APPLICATION_JSON).content("""
				{"tables":false,"stations":false,"customers":true,"invoices":true,"sales-report":true,"inventory":true,"self-ordering":false}"""))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.features.inventory").value(true));
		as(staff, get("/settings")).andExpect(status().isOk()).andExpect(jsonPath("$.features.inventory").value(true));
	}

	/** Spec business-features, "Business templates", scenario "Template keeps inventory". */
	@Test
	void templateKeepsInventory() throws Exception {
		settingsService.updateFeatures(EnumSet.of(Feature.CUSTOMERS, Feature.INVOICES, Feature.INVENTORY));
		jdbc.sql("UPDATE menu_item SET stock_tracked = TRUE, stock_qty = 7, stock_min = 2 WHERE id = ?")
			.param(tint)
			.update();

		as(boss, post("/admin/settings/template").contentType(MediaType.APPLICATION_JSON)
			.content("{\"template\":\"restaurant\"}"))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.features.inventory").value(true))
			.andExpect(jsonPath("$.features.tables").value(true));
		org.assertj.core.api.Assertions
			.assertThat(jdbc.sql("SELECT stock_tracked || ':' || stock_qty || ':' || stock_min FROM menu_item WHERE id = ?")
				.param(tint)
				.query(String.class)
				.single())
			.isEqualTo("true:7:2");

		settingsService.applyTemplate(Template.COUNTER);
		org.assertj.core.api.Assertions.assertThat(settingsService.get().features()).containsExactly(Feature.INVENTORY);
	}

	private static int seq(String number) {
		return Integer.parseInt(number.substring(number.indexOf('-') + 1));
	}

}
