package ch.paynesh.pos.floorplan;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.contains;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;
import org.openpdf.text.pdf.PdfReader;
import org.openpdf.text.pdf.parser.PdfTextExtractor;

import ch.paynesh.pos.settings.Template;
import ch.paynesh.pos.support.IntegrationTest;

/**
 * Spec floor-plan: waiter and admin endpoints (change add-floor-plan, task 2.2) and the PDF export (change
 * export-floor-plan-pdf, task 2.2).
 */
class FloorPlanApiTest extends IntegrationTest {

	private String admin;

	private long terrace;

	private long t12;

	private long t1;

	@BeforeEach
	void setUp() throws Exception {
		admin = adminToken();
		terrace = jdbc.sql("INSERT INTO table_group (name) VALUES ('Terrace') RETURNING id").query(Long.class).single();
		t12 = table("12", null, true);
		t1 = table("T1", terrace, true);
		save("""
				{"width":40,"height":25,
				 "tables":[{"id":%d,"x":4,"y":2,"w":2,"h":1,"shape":"RECT"},{"id":%d,"x":21,"y":1,"w":1,"h":1,"shape":"ROUND"}],
				 "zones":[{"groupId":%d,"x":20,"y":0,"w":10,"h":10}],
				 "elements":[{"kind":"BAR","x":0,"y":24,"w":6,"h":1,"text":"Bar"}]}"""
			.formatted(t12, t1, terrace)).andExpect(status().isOk())
			.andExpect(jsonPath("$.width").value(40))
			.andExpect(jsonPath("$.tables[*].number", contains("12", "T1")));
	}

	@Test
	void waiterReadsThePlanWithoutInactiveTables() throws Exception {
		jdbc.sql("UPDATE dining_table SET active = FALSE WHERE id = ?").param(t1).update();
		String waiter = waiterToken();
		as(waiter, get("/floor-plan")).andExpect(status().isOk())
			.andExpect(jsonPath("$.width").value(40))
			.andExpect(jsonPath("$.height").value(25))
			.andExpect(jsonPath("$.tables[*].number", contains("12")))
			.andExpect(jsonPath("$.tables[0].x").value(4))
			.andExpect(jsonPath("$.tables[0].w").value(2))
			.andExpect(jsonPath("$.tables[0].shape").value("RECT"))
			.andExpect(jsonPath("$.tables[0].active").doesNotExist())
			.andExpect(jsonPath("$.zones[0].name").value("Terrace"))
			.andExpect(jsonPath("$.zones[0].groupId").value(terrace))
			.andExpect(jsonPath("$.elements[0].kind").value("BAR"))
			.andExpect(jsonPath("$.elements[0].text").value("Bar"));
		as(admin, get("/admin/floor-plan")).andExpect(status().isOk())
			.andExpect(jsonPath("$.tables[*].number", contains("12", "T1")))
			.andExpect(jsonPath("$.tables[1].active").value(false))
			.andExpect(jsonPath("$.tables[1].shape").value("ROUND"));
		// Reactivated, it is back at its place.
		jdbc.sql("UPDATE dining_table SET active = TRUE WHERE id = ?").param(t1).update();
		as(waiter, get("/floor-plan")).andExpect(jsonPath("$.tables[1].number").value("T1"))
			.andExpect(jsonPath("$.tables[1].x").value(21));
	}

	@Test
	void renamedGroupAndRenumberedTableShowNewValues() throws Exception {
		as(admin, put("/admin/table-groups/" + terrace).contentType(MediaType.APPLICATION_JSON)
			.content(json("name", "Garden"))).andExpect(status().isOk());
		as(admin, put("/admin/tables/" + t12).contentType(MediaType.APPLICATION_JSON)
			.content(json("number", "14", "active", true))).andExpect(status().isOk());
		as(admin, get("/floor-plan")).andExpect(jsonPath("$.zones[0].name").value("Garden"))
			.andExpect(jsonPath("$.tables[0].number").value("14"))
			.andExpect(jsonPath("$.tables[0].x").value(4));
	}

	@Test
	void deletedGroupLeavesItsTablesPlacedWithoutGroup() throws Exception {
		as(admin, delete("/admin/table-groups/" + terrace)).andExpect(status().isNoContent());
		as(admin, get("/floor-plan")).andExpect(jsonPath("$.zones.length()").value(0))
			.andExpect(jsonPath("$.tables[1].number").value("T1"))
			.andExpect(jsonPath("$.tables[1].groupId").isEmpty())
			.andExpect(jsonPath("$.tables[1].x").value(21));
	}

	@Test
	void deletedTableIsGoneAndANewOneStartsNotPlaced() throws Exception {
		as(admin, delete("/admin/tables/" + t12)).andExpect(status().isNoContent());
		table("12", null, true);
		as(admin, get("/admin/floor-plan")).andExpect(jsonPath("$.tables[*].number", contains("T1")));
	}

	@Test
	void invalidSaveShowsTheFieldErrorAndKeepsThePlan() throws Exception {
		save("""
				{"width":30,"height":25,"tables":[{"id":%d,"x":4,"y":2,"w":2,"h":1,"shape":"RECT"},
				 {"id":%d,"x":29,"y":1,"w":3,"h":1,"shape":"RECT"}],"zones":[],"elements":[]}""".formatted(t1, t12))
			.andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.errors['tables[1]']").value("Table 12 lies outside the plan"));
		as(admin, get("/admin/floor-plan")).andExpect(jsonPath("$.width").value(40))
			.andExpect(jsonPath("$.zones.length()").value(1));
	}

	@Test
	void waiterCannotSave() throws Exception {
		String waiter = waiterToken();
		as(waiter, put("/admin/floor-plan").contentType(MediaType.APPLICATION_JSON)
			.content("{\"width\":30,\"height\":20,\"tables\":[],\"zones\":[],\"elements\":[]}"))
			.andExpect(status().isForbidden());
		as(waiter, get("/admin/floor-plan")).andExpect(status().isForbidden());
		assertThat(jdbc.sql("SELECT width FROM floor_plan").query(Integer.class).single()).isEqualTo(40);
	}

	@Test
	void planNeedsASession() throws Exception {
		mvc.perform(get("/floor-plan")).andExpect(status().isUnauthorized());
		mvc.perform(get("/admin/floor-plan")).andExpect(status().isUnauthorized());
		mvc.perform(put("/admin/floor-plan").contentType(MediaType.APPLICATION_JSON).content("{}"))
			.andExpect(status().isUnauthorized());
	}

	@Test
	void planIsBlockedWhileTablesAreOff() throws Exception {
		settingsService.applyTemplate(Template.SALON);
		as(admin, get("/floor-plan")).andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("feature_disabled"))
			.andExpect(jsonPath("$.detail").isNotEmpty());
		as(admin, get("/admin/floor-plan")).andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("feature_disabled"));
		save("{\"width\":30,\"height\":20,\"tables\":[],\"zones\":[],\"elements\":[]}").andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("feature_disabled"));
		assertThat(jdbc.sql("SELECT width FROM floor_plan").query(Integer.class).single()).isEqualTo(40);
	}

	@Test
	void waiterExportsThePlanAsPdf() throws Exception {
		jdbc.sql("UPDATE installation_settings SET language = 'de', business_name = 'Café Nesh'").update();
		settingsService.clearCache();
		jdbc.sql("UPDATE dining_table SET active = FALSE WHERE id = ?").param(t1).update();
		String waiter = waiterToken();

		byte[] pdf = as(waiter, get("/floor-plan.pdf")).andExpect(status().isOk())
			.andExpect(header().string("Content-Type", "application/pdf"))
			.andExpect(header().string("Cache-Control", "no-store"))
			.andExpect(header().string("Content-Disposition",
					org.hamcrest.Matchers.containsString("attachment; filename=\"Tischplan.pdf\"")))
			.andReturn()
			.getResponse()
			.getContentAsByteArray();

		var reader = new PdfReader(pdf);
		assertThat(reader.getNumberOfPages()).isEqualTo(1);
		// The 40 × 25 plan is wide: landscape (design D7).
		assertThat(reader.getPageSize(1).getWidth()).isEqualTo(Paper.A4.size().getHeight());
		assertThat(reader.getPageSize(1).getHeight()).isEqualTo(Paper.A4.size().getWidth());
		String text = new PdfTextExtractor(reader).getTextFromPage(1);
		assertThat(text).contains("Café Nesh – Tischplan", "12", "Terrace", "Bar").doesNotContain("T1");
	}

	@Test
	void adminExportsOnA2() throws Exception {
		byte[] pdf = as(admin, get("/floor-plan.pdf").param("paper", "A2")).andExpect(status().isOk())
			.andExpect(header().string("Content-Disposition", org.hamcrest.Matchers.containsString("Floor-plan.pdf")))
			.andReturn()
			.getResponse()
			.getContentAsByteArray();

		var reader = new PdfReader(pdf);
		assertThat(reader.getNumberOfPages()).isEqualTo(1);
		// The 40 × 25 plan is wide: landscape (design D7).
		assertThat(reader.getPageSize(1).getWidth()).isEqualTo(Paper.A2.size().getHeight());
		assertThat(reader.getPageSize(1).getHeight()).isEqualTo(Paper.A2.size().getWidth());
		assertThat(new PdfTextExtractor(reader).getTextFromPage(1)).contains("12", "T1");
	}

	@Test
	void unknownPaperSizeIsAValidationError() throws Exception {
		as(admin, get("/floor-plan.pdf").param("paper", "A5")).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.errors.paper").value("Paper size must be A4, A3, or A2"));
	}

	@Test
	void pdfNeedsASessionAndTables() throws Exception {
		mvc.perform(get("/floor-plan.pdf")).andExpect(status().isUnauthorized());
		settingsService.applyTemplate(Template.SALON);
		as(admin, get("/floor-plan.pdf")).andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("feature_disabled"))
			.andExpect(jsonPath("$.detail").isNotEmpty());
	}

	// --- helpers

	private ResultActions as(String token, MockHttpServletRequestBuilder request) throws Exception {
		return mvc.perform(request.header(HttpHeaders.AUTHORIZATION, bearer(token)));
	}

	private ResultActions save(String body) throws Exception {
		return as(admin, put("/admin/floor-plan").contentType(MediaType.APPLICATION_JSON).content(body));
	}

	private long table(String number, Long group, boolean active) {
		return jdbc.sql("INSERT INTO dining_table (number, group_id, active) VALUES (?, ?, ?) RETURNING id")
			.params(number, group, active)
			.query(Long.class)
			.single();
	}

}
