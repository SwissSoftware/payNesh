package ch.paynesh.pos.inventory;

import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.UncheckedIOException;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Map;

import org.apache.poi.ss.usermodel.CellStyle;
import org.apache.poi.ss.usermodel.Font;
import org.apache.poi.ss.usermodel.Row;
import org.apache.poi.ss.usermodel.Sheet;
import org.apache.poi.xssf.usermodel.XSSFWorkbook;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.common.Texts;
import ch.paynesh.pos.inventory.InventoryRepository.Movement;
import ch.paynesh.pos.inventory.InventoryRepository.StockItem;
import ch.paynesh.pos.settings.Language;

/**
 * Writes the inventory as an Excel file with the stock list and the journal of a period (spec inventory, "Inventory
 * Excel export"; change add-optional-inventory, design D5). Built like the sales report: numbers are numeric cells,
 * times are date cells in the installation's local time, texts in the business language.
 */
@Component
public class InventoryExcel {

	private final Texts texts;

	private final ZoneId zone;

	public InventoryExcel(Texts texts, @Value("${pos.time-zone}") ZoneId zone) {
		this.texts = texts;
		this.zone = zone;
	}

	/** {@code <prefix>_<from>_<to>.xlsx}, e.g. "Inventar_2026-12-01_2026-12-31.xlsx" in German. */
	public String fileName(InventoryService.Period period, Language language) {
		return texts.get(language, "inventory.fileNamePrefix") + "_" + period.from() + "_" + period.to() + ".xlsx";
	}

	/**
	 * {@code tracked} are the tracked items in display order, {@code categories} the category names by id, and
	 * {@code movements} the journal entries of the period, newest first.
	 */
	public byte[] write(List<StockItem> tracked, Map<Long, String> categories, List<Movement> movements,
			Language language) {
		try (var wb = new XSSFWorkbook(); var out = new ByteArrayOutputStream()) {
			var format = wb.createDataFormat();
			Font bold = wb.createFont();
			bold.setBold(true);
			CellStyle header = wb.createCellStyle();
			header.setFont(bold);
			CellStyle time = wb.createCellStyle();
			time.setDataFormat(format.getFormat("dd.mm.yyyy hh:mm"));

			Sheet stock = wb.createSheet(t(language, "inventory.sheet.stock"));
			header(stock, header, new int[] { 24, 36, 12, 16, 10 }, t(language, "inventory.category"),
					t(language, "inventory.item"), t(language, "inventory.stock"), t(language, "inventory.minStock"),
					t(language, "inventory.low"));
			int r = 1;
			for (StockItem item : tracked) {
				Row row = stock.createRow(r++);
				row.createCell(0).setCellValue(categories.getOrDefault(item.categoryId(), ""));
				row.createCell(1).setCellValue(item.name());
				row.createCell(2).setCellValue(item.stock());
				if (item.minStock() != null) {
					row.createCell(3).setCellValue(item.minStock());
				}
				if (item.low()) {
					row.createCell(4).setCellValue(t(language, "inventory.yes"));
				}
			}

			Sheet journal = wb.createSheet(t(language, "inventory.sheet.movements"));
			header(journal, header, new int[] { 18, 36, 22, 12, 16, 24, 40, 12 }, t(language, "inventory.time"),
					t(language, "inventory.item"), t(language, "inventory.kind"), t(language, "inventory.delta"),
					t(language, "inventory.stockAfter"), t(language, "inventory.staff"), t(language, "inventory.note"),
					t(language, "inventory.order"));
			r = 1;
			for (Movement m : movements) {
				Row row = journal.createRow(r++);
				var cell = row.createCell(0);
				cell.setCellValue(LocalDateTime.ofInstant(m.createdAt(), zone));
				cell.setCellStyle(time);
				row.createCell(1).setCellValue(m.itemName());
				row.createCell(2).setCellValue(t(language, "inventory.kind." + m.kind()));
				row.createCell(3).setCellValue(m.delta());
				row.createCell(4).setCellValue(m.stockAfter());
				row.createCell(5).setCellValue(m.staffName());
				if (m.note() != null) {
					row.createCell(6).setCellValue(m.note());
				}
				if (m.orderId() != null) {
					row.createCell(7).setCellValue(m.orderId());
				}
			}
			wb.write(out);
			return out.toByteArray();
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
	}

	private String t(Language language, String key) {
		return texts.get(language, key);
	}

	private static void header(Sheet sh, CellStyle style, int[] widths, String... titles) {
		Row row = sh.createRow(0);
		for (int c = 0; c < titles.length; c++) {
			sh.setColumnWidth(c, widths[c] * 256);
			var cell = row.createCell(c);
			cell.setCellValue(titles[c]);
			cell.setCellStyle(style);
		}
		sh.createFreezePane(0, 1);
	}

}
