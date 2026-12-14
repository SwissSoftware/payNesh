package ch.paynesh.pos.invoice;

import java.awt.Color;
import java.io.ByteArrayOutputStream;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;

import org.openpdf.text.Document;
import org.openpdf.text.Element;
import org.openpdf.text.Font;
import org.openpdf.text.Image;
import org.openpdf.text.PageSize;
import org.openpdf.text.Paragraph;
import org.openpdf.text.Phrase;
import org.openpdf.text.Rectangle;
import org.openpdf.text.Utilities;
import org.openpdf.text.pdf.ColumnText;
import org.openpdf.text.pdf.PdfPCell;
import org.openpdf.text.pdf.PdfPTable;
import org.openpdf.text.pdf.PdfWriter;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.common.Money;
import ch.paynesh.pos.common.Texts;
import ch.paynesh.pos.common.VatRates;
import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.settings.LogoStore;

/**
 * The invoice as an A4 PDF in the invoice language (spec invoicing, "A4 invoice as PDF"; add-salon-mode design D9;
 * change add-multilanguage-support, design D2). Created on
 * demand from the stored invoice only, so it can be produced again identically at any time. The customer address sits
 * in the right window of a C5 envelope (Swiss standard: 118 mm from the left, 50 mm from the top).
 */
@Component
public class InvoicePdf {

	private static final Logger log = LoggerFactory.getLogger(InvoicePdf.class);

	private static final DateTimeFormatter DATE = DateTimeFormatter.ofPattern("dd.MM.yyyy");

	private static final float MARGIN = Utilities.millimetersToPoints(20);

	/** Where the content of the first page starts, below the envelope window. */
	private static final float BODY_TOP = Utilities.millimetersToPoints(95);

	/** The logo box, top left (change add-business-logo, design D5). */
	static final float LOGO_TOP_MM = 20;

	static final float LOGO_MAX_WIDTH_MM = 60;

	static final float LOGO_MAX_HEIGHT_MM = 20;

	/** Gap between the logo and the sender block. */
	private static final float LOGO_GAP_MM = 3;

	private static final Color GREY = new Color(0x60, 0x60, 0x60);

	private static final Color RED = new Color(0xB0, 0x00, 0x20);

	private final ZoneId zone;

	private final LogoStore logos;

	private final Texts texts;

	public InvoicePdf(@Value("${pos.time-zone}") ZoneId zone, LogoStore logos, Texts texts) {
		this.zone = zone;
		this.logos = logos;
		this.texts = texts;
	}

	/** {@code <prefix>-<number>.pdf} in the invoice language, e.g. "Rechnung-2026-0042.pdf". */
	public String fileName(Invoice invoice) {
		return texts.get(invoice.language(), "invoice.fileNamePrefix") + "-" + invoice.number() + ".pdf";
	}

	public byte[] render(Invoice invoice, String currency) {
		Language lang = invoice.language();
		var out = new ByteArrayOutputStream();
		// The first page starts its content below the address window; later pages use the normal margin.
		var doc = new Document(PageSize.A4, MARGIN, MARGIN, BODY_TOP, MARGIN);
		PdfWriter writer = PdfWriter.getInstance(doc, out);
		doc.addTitle(texts.get(lang, "invoice.title", invoice.number()));
		doc.addAuthor(invoice.business().name());
		doc.open();
		doc.setMargins(MARGIN, MARGIN, MARGIN, MARGIN);

		Font normal = font(false, 10, null);
		Font small = font(false, 8, GREY);
		Font bold = font(true, 10, null);

		// Logo, top left, if the invoice was issued with one; the sender block moves below it (design D5).
		Invoice.Business b = invoice.business();
		float senderTopMm = 20;
		Image logo = logo(invoice);
		if (logo != null) {
			logo.scaleToFit(Utilities.millimetersToPoints(LOGO_MAX_WIDTH_MM),
					Utilities.millimetersToPoints(LOGO_MAX_HEIGHT_MM));
			float top = PageSize.A4.getHeight() - Utilities.millimetersToPoints(LOGO_TOP_MM);
			logo.setAbsolutePosition(MARGIN, top - logo.getScaledHeight());
			writer.getDirectContent().addImage(logo);
			senderTopMm = LOGO_TOP_MM + Utilities.pointsToMillimeters(logo.getScaledHeight()) + LOGO_GAP_MM;
		}

		// Sender block, top left.
		var sender = new Phrase();
		sender.add(new Phrase(b.name() + "\n", font(true, 12, null)));
		sender.add(new Phrase(b.street() + "\n" + b.postalCode() + " " + b.city() + "\n", normal));
		for (String contact : contacts(b, texts.get(lang, "invoice.phone", b.phone()))) {
			sender.add(new Phrase(contact + "\n", small));
		}
		place(writer, sender, MARGIN, senderTopMm, 95, 40);

		// Recipient in the envelope window; left empty for an invoice without customer (design D3).
		Invoice.CustomerCopy c = invoice.customer();
		if (c != null) {
			var recipient = new Phrase();
			recipient.add(new Phrase(c.name() + "\n", normal));
			if (c.street() != null) {
				recipient.add(new Phrase(c.street() + "\n", normal));
			}
			String place = ((c.postalCode() == null ? "" : c.postalCode()) + " " + (c.city() == null ? "" : c.city()))
				.trim();
			if (!place.isEmpty()) {
				recipient.add(new Phrase(place + "\n", normal));
			}
			place(writer, recipient, Utilities.millimetersToPoints(118), 50, 72, 30);
		}

		doc.add(new Paragraph(texts.get(lang, "invoice.title", invoice.number()), font(true, 16, null)));
		doc.add(new Paragraph(texts.get(lang, "invoice.dateLabel", DATE.format(invoice.invoiceDate()))
				+ (c == null ? "" : "     " + texts.get(lang, "invoice.customerNumber", String.valueOf(c.number()))),
				normal));
		if (invoice.status() == Invoice.Status.CANCELLED) {
			var cancelled = new Paragraph(texts.get(lang, "invoice.cancelledBanner",
					texts.get(lang, "invoice.cancelledMark"), DATE.format(invoice.cancelledAt().atZone(zone)),
					invoice.cancelReason()), font(true, 12, RED));
			cancelled.setSpacingBefore(6);
			doc.add(cancelled);
		}

		doc.add(lines(invoice, normal, small, bold, currency, lang));
		if (invoice.vatEnabled()) {
			doc.add(vat(invoice, normal, bold, lang));
		}

		var footer = new Paragraph();
		footer.setSpacingBefore(18);
		if (b.iban() != null) {
			footer.add(new Phrase(texts.get(lang, "invoice.bank", b.iban().replaceAll("(.{4})(?!$)", "$1 "))
					+ (b.accountHolder() != null ? ", " + b.accountHolder() : "") + "\n", normal));
		}
		footer.add(new Phrase(texts.get(lang, "invoice.thanksPdf"), normal));
		doc.add(footer);

		doc.close();
		return out.toByteArray();
	}

	/** The logo of the invoice, or null if it has none or the file is missing (design D4: never fail). */
	private Image logo(Invoice invoice) {
		String ref = invoice.business().logoRef();
		if (ref == null) {
			return null;
		}
		byte[] png = logos.read(ref).orElse(null);
		if (png == null) {
			log.warn("Logo {} of invoice {} is missing; rendering the PDF without it", ref, invoice.number());
			return null;
		}
		try {
			return Image.getInstance(png);
		}
		catch (Exception ex) {
			log.warn("Logo {} of invoice {} cannot be read; rendering the PDF without it", ref, invoice.number(), ex);
			return null;
		}
	}

	private PdfPTable lines(Invoice invoice, Font normal, Font small, Font bold, String currency, Language lang) {
		boolean vat = invoice.vatEnabled();
		// The quantity column fits the longest heading of all languages ("Quantité", "Quantità", "Cantidad").
		var table = new PdfPTable(vat ? new float[] { 12, 48, 14, 10, 16 } : new float[] { 12, 58, 14, 16 });
		table.setWidthPercentage(100);
		table.setSpacingBefore(14);
		table.setHeaderRows(1);
		header(table, bold, texts.get(lang, "invoice.column.qty"), texts.get(lang, "invoice.column.service"),
				texts.get(lang, "invoice.column.price"), vat ? texts.get(lang, "invoice.column.vat") : null,
				texts.get(lang, "invoice.column.amount"));
		for (Invoice.Line l : invoice.lines()) {
			table.addCell(cell(String.valueOf(l.qty()), normal, Element.ALIGN_RIGHT, false));
			var name = new Phrase(l.name(), normal);
			if (l.note() != null) {
				name.add(new Phrase("\n" + l.note(), small));
			}
			var nameCell = new PdfPCell(name);
			style(nameCell, Element.ALIGN_LEFT, false);
			table.addCell(nameCell);
			table.addCell(cell(Money.format(l.unitPriceRappen()), normal, Element.ALIGN_RIGHT, false));
			if (vat) {
				table.addCell(cell(VatRates.format(l.vatRatePermille()) + "%", normal, Element.ALIGN_RIGHT, false));
			}
			table.addCell(cell(Money.format(l.amountRappen()), normal, Element.ALIGN_RIGHT, false));
		}
		var label = cell(texts.get(lang, "invoice.total", currency), bold, Element.ALIGN_LEFT, true);
		label.setColspan(vat ? 4 : 3);
		table.addCell(label);
		table.addCell(cell(Money.format(invoice.totalRappen()), bold, Element.ALIGN_RIGHT, true));
		return table;
	}

	private PdfPTable vat(Invoice invoice, Font normal, Font bold, Language lang) {
		var table = new PdfPTable(new float[] { 25, 25, 25, 25 });
		table.setWidthPercentage(60);
		table.setHorizontalAlignment(Element.ALIGN_RIGHT);
		table.setSpacingBefore(12);
		var uid = cell(texts.get(lang, "invoice.vatNumber", invoice.vatUid()), normal, Element.ALIGN_LEFT, false);
		uid.setColspan(4);
		table.addCell(uid);
		for (String title : new String[] { texts.get(lang, "invoice.vat.rate"), texts.get(lang, "invoice.vat.net"),
				texts.get(lang, "invoice.vat.vat"), texts.get(lang, "invoice.vat.gross") }) {
			table.addCell(cell(title, bold, Element.ALIGN_RIGHT, true));
		}
		for (Vat.Row r : invoice.vat()) {
			table.addCell(cell(VatRates.format(r.ratePermille()) + "%", normal, Element.ALIGN_RIGHT, false));
			table.addCell(cell(Money.format(r.netRappen()), normal, Element.ALIGN_RIGHT, false));
			table.addCell(cell(Money.format(r.vatRappen()), normal, Element.ALIGN_RIGHT, false));
			table.addCell(cell(Money.format(r.grossRappen()), normal, Element.ALIGN_RIGHT, false));
		}
		return table;
	}

	private static void header(PdfPTable table, Font bold, String... titles) {
		for (int i = 0; i < titles.length; i++) {
			if (titles[i] != null) {
				table.addCell(cell(titles[i], bold, i == 1 ? Element.ALIGN_LEFT : Element.ALIGN_RIGHT, true));
			}
		}
	}

	private static PdfPCell cell(String text, Font font, int align, boolean line) {
		var cell = new PdfPCell(new Phrase(text, font));
		style(cell, align, line);
		return cell;
	}

	private static void style(PdfPCell cell, int align, boolean line) {
		cell.setHorizontalAlignment(align);
		cell.setBorder(line ? Rectangle.TOP | Rectangle.BOTTOM : Rectangle.NO_BORDER);
		cell.setPaddingTop(3);
		cell.setPaddingBottom(4);
	}

	private static List<String> contacts(Invoice.Business b, String phone) {
		var list = new ArrayList<String>();
		if (b.phone() != null) {
			list.add(phone);
		}
		if (b.email() != null) {
			list.add(b.email());
		}
		if (b.website() != null) {
			list.add(b.website());
		}
		return list;
	}

	/** Places text in a box {@code topMm} from the top of the page, {@code widthMm} wide and {@code heightMm} high. */
	private static void place(PdfWriter writer, Phrase text, float x, float topMm, float widthMm, float heightMm) {
		float top = PageSize.A4.getHeight() - Utilities.millimetersToPoints(topMm);
		var column = new ColumnText(writer.getDirectContent());
		column.setSimpleColumn(text, x, top - Utilities.millimetersToPoints(heightMm),
				x + Utilities.millimetersToPoints(widthMm), top, 13, Element.ALIGN_LEFT);
		column.go();
	}

	private static Font font(boolean bold, float size, Color color) {
		var font = new Font(bold ? PdfFonts.bold() : PdfFonts.regular(), size);
		if (color != null) {
			font.setColor(color);
		}
		return font;
	}

}
