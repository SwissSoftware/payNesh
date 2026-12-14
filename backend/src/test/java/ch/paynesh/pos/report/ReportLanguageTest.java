package ch.paynesh.pos.report;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.io.ByteArrayInputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.regex.Pattern;

import org.apache.poi.ss.usermodel.Row;
import org.apache.poi.ss.usermodel.Sheet;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.EnumSource;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpHeaders;

import ch.paynesh.pos.settings.Language;

/**
 * The Excel export in the business language (spec sales-reporting, "Excel export"; spec localization, "Excel report in
 * Spanish"; change add-multilanguage-support, task 4.4).
 */
class ReportLanguageTest extends ReportTestSupport {

	private static final Pattern FORBIDDEN = Pattern.compile("[\\[\\]:*?/\\\\]");

	@Autowired
	SalesReportExcel excel;

	@Test
	void exportOctoberInEnglish() throws Exception {
		setLanguage(Language.EN);

		try (var wb = new XSSFWorkbook(new ByteArrayInputStream(export("Report_2026-10-01_2026-10-31.xlsx")))) {
			assertThat(sheetNames(wb)).containsExactly("Overview", "Days", "Services", "Customers", "Invoices", "Lines");
			assertThat(wb.getSheet("Invoices").getRow(0).getCell(6).getStringCellValue()).isEqualTo("Status");
			assertThat(column(wb.getSheet("Invoices"), 6)).contains("cancelled", "paid").doesNotContain("storniert");
			assertThat(column(wb.getSheet("Invoices"), 7)).contains("Cash");
		}
	}

	@Test
	void exportInSpanish() throws Exception {
		setLanguage(Language.ES);

		try (var wb = new XSSFWorkbook(new ByteArrayInputStream(export("Informe_2026-10-01_2026-10-31.xlsx")))) {
			assertThat(sheetNames(wb)).containsExactly("Resumen", "Días", "Servicios", "Clientes", "Facturas",
					"Líneas");
			Row header = wb.getSheet("Facturas").getRow(0);
			assertThat(header.getCell(0).getStringCellValue()).isEqualTo("Factura");
			assertThat(header.getCell(7).getStringCellValue()).isEqualTo("Método de pago");
			assertThat(column(wb.getSheet("Facturas"), 6)).contains("anulada", "pagada");
			assertThat(column(wb.getSheet("Facturas"), 7)).contains("Efectivo");
		}
	}

	@Test
	void germanExportIsUnchanged() throws Exception {
		try (var wb = new XSSFWorkbook(new ByteArrayInputStream(export("Rapport_2026-10-01_2026-10-31.xlsx")))) {
			assertThat(sheetNames(wb)).containsExactly("Übersicht", "Tage", "Dienstleistungen", "Kunden", "Rechnungen",
					"Positionen");
			assertThat(column(wb.getSheet("Rechnungen"), 6)).contains("storniert", "bezahlt");
			assertThat(column(wb.getSheet("Rechnungen"), 7)).contains("Bar");
		}
	}

	/** Excel allows at most 31 characters and none of []:*?/\ in a sheet name. */
	@ParameterizedTest
	@EnumSource(Language.class)
	void sheetNamesAreValidInEveryLanguage(Language language) {
		assertThat(excel.sheetNames(language)).hasSize(6).doesNotHaveDuplicates().allSatisfy(name -> {
			assertThat(name.length()).as(name).isBetween(1, 31);
			assertThat(FORBIDDEN.matcher(name).find()).as(name).isFalse();
		});
	}

	private byte[] export(String fileName) throws Exception {
		return mvc.perform(get("/admin/reports/sales.xlsx?from=2026-10-01&to=2026-10-31")
			.header(HttpHeaders.AUTHORIZATION, bearer(boss))
			.header(HttpHeaders.ACCEPT, "*/*"))
			.andExpect(status().isOk())
			.andExpect(header().string(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"" + fileName + "\""))
			.andReturn()
			.getResponse()
			.getContentAsByteArray();
	}

	private static List<String> sheetNames(XSSFWorkbook wb) {
		List<String> names = new ArrayList<>();
		wb.forEach(s -> names.add(s.getSheetName()));
		return names;
	}

	private static List<String> column(Sheet sheet, int column) {
		List<String> values = new ArrayList<>();
		for (int i = 1; i <= sheet.getLastRowNum(); i++) {
			var cell = sheet.getRow(i).getCell(column);
			if (cell != null) {
				values.add(cell.getStringCellValue());
			}
		}
		return values;
	}

}
