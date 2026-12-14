package ch.paynesh.pos.report;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.UncheckedIOException;
import java.time.LocalDate;
import java.util.List;

import org.apache.poi.ss.usermodel.CellStyle;
import org.apache.poi.ss.usermodel.Font;
import org.apache.poi.ss.usermodel.Row;
import org.apache.poi.ss.usermodel.Sheet;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.common.Texts;
import ch.paynesh.pos.common.VatRates;
import ch.paynesh.pos.settings.Language;

/**
 * Writes a {@link SalesReport} as an Excel file (spec sales-reporting, "Excel export"; add-salon-mode design D10).
 * Amounts are numeric cells with two decimals, dates are date cells, and every sheet has a header row. File name,
 * sheet names, headers, payment methods, and statuses are in the business language (spec sales-reporting, "Excel
 * export"; change add-multilanguage-support, design D4).
 */
@Component
public class SalesReportExcel {

	/** The sheets in order, as message keys. */
	static final List<String> SHEETS = List.of("report.sheet.overview", "report.sheet.days", "report.sheet.services",
			"report.sheet.customers", "report.sheet.invoices", "report.sheet.lines");

	private final Texts texts;

	public SalesReportExcel(Texts texts) {
		this.texts = texts;
	}

	/** {@code <prefix>_<from>_<to>.xlsx}, e.g. "Rapport_2026-10-01_2026-10-31.xlsx" in German. */
	public String fileName(SalesReport report, Language language) {
		return texts.get(language, "report.fileNamePrefix") + "_" + report.from() + "_" + report.to() + ".xlsx";
	}

	/** The sheet names in {@code language}, in order. */
	public List<String> sheetNames(Language language) {
		return SHEETS.stream().map(key -> texts.get(language, key)).toList();
	}

	public byte[] write(SalesReport r, String currency, Language language) {
		L l = (key, args) -> texts.get(language, key, args);
		List<String> names = sheetNames(language);
		try (var wb = new XSSFWorkbook(); var out = new ByteArrayOutputStream()) {
			var s = new Styles(wb);
			overview(wb.createSheet(names.get(0)), s, r, currency, l);
			days(wb.createSheet(names.get(1)), s, r, currency, l);
			services(wb.createSheet(names.get(2)), s, r, currency, l);
			customers(wb.createSheet(names.get(3)), s, r, currency, l);
			invoices(wb.createSheet(names.get(4)), s, r, currency, l);
			lines(wb.createSheet(names.get(5)), s, r, currency, l);
			wb.write(out);
			return out.toByteArray();
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
	}

	/** Looks up a text in the report's language. */
	@FunctionalInterface
	private interface L {

		String t(String key, Object... args);

	}

	private static void overview(Sheet sh, Styles s, SalesReport r, String currency, L l) {
		header(sh, s, 30, 16, l.t("report.metric"), l.t("report.value"));
		int i = 1;
		i = dateRow(sh, s, i, l.t("report.from"), r.from());
		i = dateRow(sh, s, i, l.t("report.to"), r.to());
		i = amountRow(sh, s, i, l.t("report.revenue", currency), r.summary().revenueRappen());
		Row count = sh.createRow(i++);
		count.createCell(0).setCellValue(l.t("report.invoiceCount"));
		count.createCell(1).setCellValue(r.summary().invoiceCount());
		i = amountRow(sh, s, i, l.t("report.paid", currency), r.summary().paidRappen());
		i = amountRow(sh, s, i, l.t("report.open", currency), r.summary().openRappen());
		for (var m : r.summary().byMethod()) {
			i = amountRow(sh, s, i, l.t("report.paidWith", l.t("report.method." + m.method()), currency), m.rappen());
		}
		for (var v : r.summary().vat()) {
			String rate = VatRates.format(v.ratePermille()) + "%";
			i = amountRow(sh, s, i, l.t("report.vatGross", rate, currency), v.grossRappen());
			i = amountRow(sh, s, i, l.t("report.vatNet", rate, currency), v.netRappen());
			i = amountRow(sh, s, i, l.t("report.vatTax", rate, currency), v.vatRappen());
		}
	}

	private static void days(Sheet sh, Styles s, SalesReport r, String currency, L l) {
		header(sh, s, 14, 16, 18, l.t("report.date"), l.t("report.revenue", currency), l.t("report.invoiceCount"));
		int i = 1;
		for (var d : r.days()) {
			Row row = sh.createRow(i++);
			date(row, 0, d.date(), s);
			amount(row, 1, d.revenueRappen(), s);
			row.createCell(2).setCellValue(d.invoiceCount());
		}
	}

	private static void services(Sheet sh, Styles s, SalesReport r, String currency, L l) {
		header(sh, s, 36, 10, 16, l.t("report.service"), l.t("report.quantity"), l.t("report.revenue", currency));
		int i = 1;
		for (var x : r.services()) {
			Row row = sh.createRow(i++);
			row.createCell(0).setCellValue(x.name());
			row.createCell(1).setCellValue(x.quantity());
			amount(row, 2, x.revenueRappen(), s);
		}
	}

	private static void customers(Sheet sh, Styles s, SalesReport r, String currency, L l) {
		header(sh, s, 12, 30, 18, 16, l.t("report.customerNumber"), l.t("report.name"), l.t("report.invoiceCount"),
				l.t("report.revenue", currency));
		int i = 1;
		for (var c : r.customers()) {
			Row row = sh.createRow(i++);
			number(row.createCell(0), c.number());
			row.createCell(1).setCellValue(c.name());
			row.createCell(2).setCellValue(c.invoiceCount());
			amount(row, 3, c.revenueRappen(), s);
		}
	}

	private static void invoices(Sheet sh, Styles s, SalesReport r, String currency, L l) {
		header(sh, s, 14, 12, 12, 30, 14, 12, 12, 14, 14, l.t("report.invoice"), l.t("report.date"),
				l.t("report.customerNumber"), l.t("report.customer"), l.t("report.total", currency),
				l.t("report.vat", currency), l.t("report.status"), l.t("report.paymentMethod"), l.t("report.paidOn"));
		int i = 1;
		for (var x : r.invoices()) {
			Row row = sh.createRow(i++);
			row.createCell(0).setCellValue(x.number());
			date(row, 1, x.date(), s);
			number(row.createCell(2), x.customerNumber());
			row.createCell(3).setCellValue(x.customerName());
			amount(row, 4, x.totalRappen(), s);
			amount(row, 5, x.vatRappen(), s);
			row.createCell(6).setCellValue(l.t("report.status." + x.status()));
			if (x.paymentMethod() != null) {
				row.createCell(7).setCellValue(l.t("report.method." + x.paymentMethod()));
			}
			if (x.paidOn() != null) {
				date(row, 8, x.paidOn(), s);
			}
		}
	}

	private static void lines(Sheet sh, Styles s, SalesReport r, String currency, L l) {
		header(sh, s, 14, 12, 12, 30, 30, 20, 10, 14, 10, 14, l.t("report.invoice"), l.t("report.date"),
				l.t("report.customerNumber"), l.t("report.customer"), l.t("report.service"), l.t("report.category"),
				l.t("report.quantity"), l.t("report.price", currency), l.t("report.vatPercent"),
				l.t("report.amount", currency));
		int i = 1;
		for (var x : r.lines()) {
			Row row = sh.createRow(i++);
			row.createCell(0).setCellValue(x.invoiceNumber());
			date(row, 1, x.date(), s);
			number(row.createCell(2), x.customerNumber());
			row.createCell(3).setCellValue(x.customerName());
			row.createCell(4).setCellValue(x.service());
			row.createCell(5).setCellValue(x.category());
			row.createCell(6).setCellValue(x.quantity());
			amount(row, 7, x.unitPriceRappen(), s);
			var rate = row.createCell(8);
			rate.setCellValue(x.vatRatePermille() / 10.0);
			rate.setCellStyle(s.percent);
			amount(row, 9, x.amountRappen(), s);
		}
	}

	/** Header titles follow the column widths (in characters): {@code header(sh, s, 14, 16, "A", "B")}. */
	/** An empty cell for an invoice without customer (change invoices-without-customer, design D4). */
	private static void number(org.apache.poi.ss.usermodel.Cell cell, Integer value) {
		if (value != null) {
			cell.setCellValue(value);
		}
	}

	private static void header(Sheet sh, Styles s, Object... widthsThenTitles) {
		List<Object> all = List.of(widthsThenTitles);
		int columns = all.size() / 2;
		Row row = sh.createRow(0);
		for (int c = 0; c < columns; c++) {
			sh.setColumnWidth(c, (Integer) all.get(c) * 256);
			var cell = row.createCell(c);
			cell.setCellValue((String) all.get(columns + c));
			cell.setCellStyle(s.header);
		}
		sh.createFreezePane(0, 1);
	}

	private static int amountRow(Sheet sh, Styles s, int i, String label, long rappen) {
		Row row = sh.createRow(i);
		row.createCell(0).setCellValue(label);
		amount(row, 1, rappen, s);
		return i + 1;
	}

	private static int dateRow(Sheet sh, Styles s, int i, String label, LocalDate value) {
		Row row = sh.createRow(i);
		row.createCell(0).setCellValue(label);
		date(row, 1, value, s);
		return i + 1;
	}

	/** Rappen are integers, so Rappen / 100 is the exact two-decimal amount as far as a double can hold it. */
	private static void amount(Row row, int column, long rappen, Styles s) {
		var cell = row.createCell(column);
		cell.setCellValue(rappen / 100.0);
		cell.setCellStyle(s.amount);
	}

	private static void date(Row row, int column, LocalDate value, Styles s) {
		var cell = row.createCell(column);
		cell.setCellValue(value);
		cell.setCellStyle(s.date);
	}

	private static final class Styles {

		final CellStyle header;

		final CellStyle amount;

		final CellStyle date;

		final CellStyle percent;

		Styles(XSSFWorkbook wb) {
			var format = wb.createDataFormat();
			Font bold = wb.createFont();
			bold.setBold(true);
			header = wb.createCellStyle();
			header.setFont(bold);
			amount = wb.createCellStyle();
			amount.setDataFormat(format.getFormat("#,##0.00"));
			date = wb.createCellStyle();
			date.setDataFormat(format.getFormat("dd.mm.yyyy"));
			percent = wb.createCellStyle();
			percent.setDataFormat(format.getFormat("0.0"));
		}

	}

}
