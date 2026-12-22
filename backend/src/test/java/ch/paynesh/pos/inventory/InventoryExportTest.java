package ch.paynesh.pos.inventory;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.io.ByteArrayInputStream;
import java.time.LocalDateTime;

import org.apache.poi.ss.usermodel.CellType;
import org.apache.poi.ss.usermodel.Sheet;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.junit.jupiter.api.Test;

import ch.paynesh.pos.settings.Language;

/** Spec inventory, "Inventory Excel export" (change add-optional-inventory, task 4.1). */
class InventoryExportTest extends InventoryTestSupport {

	/** Scenario "Export this month". */
	@Test
	void exportThisMonth() throws Exception {
		track(cola, 10, 6);
		at("2026-11-30T12:00:00Z");
		sendOrder(line(cola, 4));
		at("2026-12-05T09:15:00Z");
		track(tiramisu, 3, null);
		at("2026-12-05T09:15:00Z");
		// 31 December 23:30 in Zurich is still December.
		receipt(tiramisu, 2, "Bakery").andExpect(status().isCreated());
		at("2026-12-31T22:30:00Z");
		receipt(tiramisu, 1, "January").andExpect(status().isCreated());
		at("2026-12-31T23:30:00Z");

		byte[] file = as(boss, get("/admin/inventory/export.xlsx?from=2026-12-01&to=2026-12-31")).andExpect(status().isOk())
			.andExpect(header().string("Content-Disposition", org.hamcrest.Matchers
				.containsString("Inventory_2026-12-01_2026-12-31.xlsx")))
			.andReturn()
			.getResponse()
			.getContentAsByteArray();

		try (var wb = new XSSFWorkbook(new ByteArrayInputStream(file))) {
			assertThat(wb.getNumberOfSheets()).isEqualTo(2);
			Sheet stock = wb.getSheetAt(0);
			assertThat(stock.getSheetName()).isEqualTo("Stock");
			assertThat(stock.getRow(0).getCell(0).getStringCellValue()).isEqualTo("Category");
			assertThat(stock.getLastRowNum()).isEqualTo(2);
			assertThat(stock.getRow(1).getCell(0).getStringCellValue()).isEqualTo("Drinks");
			assertThat(stock.getRow(1).getCell(1).getStringCellValue()).isEqualTo("Cola");
			assertThat(stock.getRow(1).getCell(2).getCellType()).isEqualTo(CellType.NUMERIC);
			assertThat(stock.getRow(1).getCell(2).getNumericCellValue()).isEqualTo(6);
			assertThat(stock.getRow(1).getCell(3).getNumericCellValue()).isEqualTo(6);
			assertThat(stock.getRow(1).getCell(4).getStringCellValue()).isEqualTo("Yes");
			assertThat(stock.getRow(2).getCell(1).getStringCellValue()).isEqualTo("Tiramisu");
			assertThat(stock.getRow(2).getCell(2).getNumericCellValue()).isEqualTo(6);
			assertThat(stock.getRow(2).getCell(3)).isNull();

			Sheet journal = wb.getSheetAt(1);
			assertThat(journal.getSheetName()).isEqualTo("Movements");
			// Newest first: receipt 31.12. 23:30 local, start of Tiramisu, sale of Cola; not the start in November or
			// the receipt in January.
			assertThat(journal.getLastRowNum()).isEqualTo(3);
			assertThat(journal.getRow(1).getCell(0).getLocalDateTimeCellValue())
				.isEqualTo(LocalDateTime.parse("2026-12-31T23:30"));
			assertThat(journal.getRow(1).getCell(2).getStringCellValue()).isEqualTo("Goods receipt");
			assertThat(journal.getRow(1).getCell(6).getStringCellValue()).isEqualTo("Bakery");
			assertThat(journal.getRow(3).getCell(0).getLocalDateTimeCellValue())
				.isEqualTo(LocalDateTime.parse("2026-12-05T10:15"));
			assertThat(journal.getRow(3).getCell(1).getStringCellValue()).isEqualTo("Cola");
			assertThat(journal.getRow(3).getCell(2).getStringCellValue()).isEqualTo("Sale");
			assertThat(journal.getRow(3).getCell(3).getNumericCellValue()).isEqualTo(-4);
			assertThat(journal.getRow(3).getCell(4).getNumericCellValue()).isEqualTo(6);
			assertThat(journal.getRow(3).getCell(5).getStringCellValue()).isEqualTo("anna Display");
			assertThat(journal.getRow(3).getCell(7).getCellType()).isEqualTo(CellType.NUMERIC);
		}
	}

	/** Moves the newest journal entry to {@code instant}; moving the clock would end the login sessions. */
	private void at(String instant) {
		jdbc.sql("UPDATE stock_movement SET created_at = CAST(? AS TIMESTAMPTZ) WHERE id = (SELECT max(id) FROM stock_movement)")
			.param(instant)
			.update();
	}

	/** Without a period, the current month is exported. */
	@Test
	void defaultIsTheCurrentMonth() throws Exception {
		var today = java.time.LocalDate.ofInstant(clock.instant(), java.time.ZoneId.of("Europe/Zurich"));
		var first = today.withDayOfMonth(1);
		as(boss, get("/admin/inventory/export.xlsx")).andExpect(status().isOk())
			.andExpect(header().string("Content-Disposition", org.hamcrest.Matchers
				.containsString("Inventory_" + first + "_" + today.withDayOfMonth(today.lengthOfMonth()) + ".xlsx")));
	}

	/** Sheet names and the file name follow the business language. */
	@Test
	void exportInGerman() throws Exception {
		setLanguage(Language.DE);
		byte[] file = as(boss, get("/admin/inventory/export.xlsx?from=2026-12-01&to=2026-12-31"))
			.andExpect(status().isOk())
			.andExpect(header().string("Content-Disposition",
					org.hamcrest.Matchers.containsString("Inventar_2026-12-01_2026-12-31.xlsx")))
			.andReturn()
			.getResponse()
			.getContentAsByteArray();
		try (var wb = new XSSFWorkbook(new ByteArrayInputStream(file))) {
			assertThat(wb.getSheetAt(0).getSheetName()).isEqualTo("Bestand");
			assertThat(wb.getSheetAt(1).getSheetName()).isEqualTo("Bewegungen");
		}
	}

	/** Scenario "Period too long". */
	@Test
	void periodTooLong() throws Exception {
		as(boss, get("/admin/inventory/export.xlsx?from=2026-01-01&to=2027-02-04")).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.errors.to").value("The period must be at most 366 days"));
	}

}
