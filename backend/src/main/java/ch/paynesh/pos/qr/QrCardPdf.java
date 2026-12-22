package ch.paynesh.pos.qr;

import java.io.ByteArrayOutputStream;
import java.util.List;
import java.util.Map;

import org.openpdf.text.Document;
import org.openpdf.text.PageSize;
import org.openpdf.text.Rectangle;
import org.openpdf.text.pdf.BaseFont;
import org.openpdf.text.pdf.PdfContentByte;
import org.openpdf.text.pdf.PdfWriter;

import com.google.zxing.BarcodeFormat;
import com.google.zxing.EncodeHintType;
import com.google.zxing.WriterException;
import com.google.zxing.common.BitMatrix;
import com.google.zxing.qrcode.QRCodeWriter;
import com.google.zxing.qrcode.decoder.ErrorCorrectionLevel;

import ch.paynesh.pos.invoice.PdfFonts;

/**
 * QR code cards on A4, 2 × 3 per page with cut marks (change self-ordering, design D8). The QR code is drawn as
 * rectangles, so it stays sharp at any print size.
 */
public final class QrCardPdf {

	/** One card: {@code title} large (e.g. "Table 12"), {@code subtitle} below it or null. */
	public record Card(String url, String title, String subtitle, String businessName, String instruction) {
	}

	private static final int COLUMNS = 2;

	private static final int ROWS = 3;

	private static final float MARGIN = 28;

	private static final float QR_SIZE = 170;

	private static final float CUT_MARK = 10;

	private QrCardPdf() {
	}

	public static byte[] render(List<Card> cards) {
		var out = new ByteArrayOutputStream();
		Rectangle page = PageSize.A4;
		try (var document = new Document(page, 0, 0, 0, 0)) {
			PdfWriter writer = PdfWriter.getInstance(document, out);
			document.open();
			float cardWidth = (page.getWidth() - 2 * MARGIN) / COLUMNS;
			float cardHeight = (page.getHeight() - 2 * MARGIN) / ROWS;
			for (int i = 0; i < cards.size(); i++) {
				int slot = i % (COLUMNS * ROWS);
				if (slot == 0) {
					if (i > 0) {
						document.newPage();
					}
					cutMarks(writer.getDirectContent(), page, cardWidth, cardHeight);
				}
				float x = MARGIN + (slot % COLUMNS) * cardWidth;
				float top = page.getHeight() - MARGIN - (slot / COLUMNS) * cardHeight;
				card(writer.getDirectContent(), cards.get(i), x, top, cardWidth);
			}
			if (cards.isEmpty()) {
				writer.setPageEmpty(false);
			}
		}
		return out.toByteArray();
	}

	private static void card(PdfContentByte cb, Card card, float x, float top, float width) {
		float center = x + width / 2;
		float y = top - 34;
		text(cb, PdfFonts.bold(), 20, center, y, card.title(), width - 20);
		if (card.subtitle() != null && !card.subtitle().isBlank()) {
			y -= 18;
			text(cb, PdfFonts.regular(), 12, center, y, card.subtitle(), width - 20);
		}
		float qrTop = top - 64;
		qr(cb, card.url(), center - QR_SIZE / 2, qrTop - QR_SIZE, QR_SIZE);
		y = qrTop - QR_SIZE - 18;
		text(cb, PdfFonts.regular(), 10, center, y, card.instruction(), width - 20);
		y -= 16;
		text(cb, PdfFonts.bold(), 12, center, y, card.businessName(), width - 20);
	}

	/** Centered text, shrunk until it fits {@code maxWidth}. */
	private static void text(PdfContentByte cb, BaseFont font, float size, float center, float y, String text,
			float maxWidth) {
		if (text == null || text.isEmpty()) {
			return;
		}
		float s = size;
		while (s > 6 && font.getWidthPoint(text, s) > maxWidth) {
			s -= 0.5f;
		}
		cb.beginText();
		cb.setFontAndSize(font, s);
		cb.showTextAligned(PdfContentByte.ALIGN_CENTER, text, center, y, 0);
		cb.endText();
	}

	/** Draws the QR code of {@code content} with its lower left corner at ({@code x}, {@code y}). */
	static void qr(PdfContentByte cb, String content, float x, float y, float size) {
		BitMatrix matrix = matrix(content);
		int modules = matrix.getWidth();
		float module = size / modules;
		cb.saveState();
		cb.setRGBColorFill(0, 0, 0);
		for (int row = 0; row < modules; row++) {
			int col = 0;
			while (col < modules) {
				if (!matrix.get(col, row)) {
					col++;
					continue;
				}
				int start = col;
				while (col < modules && matrix.get(col, row)) {
					col++;
				}
				cb.rectangle(x + start * module, y + size - (row + 1) * module, (col - start) * module, module);
			}
		}
		cb.fill();
		cb.restoreState();
	}

	/** The QR code with a quiet zone of 4 modules, error correction M. */
	static BitMatrix matrix(String content) {
		try {
			return new QRCodeWriter().encode(content, BarcodeFormat.QR_CODE, 0, 0,
					Map.of(EncodeHintType.ERROR_CORRECTION, ErrorCorrectionLevel.M, EncodeHintType.MARGIN, 4,
							EncodeHintType.CHARACTER_SET, "UTF-8"));
		}
		catch (WriterException ex) {
			throw new IllegalArgumentException("Cannot encode QR code", ex);
		}
	}

	private static void cutMarks(PdfContentByte cb, Rectangle page, float cardWidth, float cardHeight) {
		cb.saveState();
		cb.setLineWidth(0.3f);
		cb.setGrayStroke(0.5f);
		for (int c = 0; c <= COLUMNS; c++) {
			for (int r = 0; r <= ROWS; r++) {
				float x = MARGIN + c * cardWidth;
				float y = MARGIN + r * cardHeight;
				cb.moveTo(x - CUT_MARK / 2, y);
				cb.lineTo(x + CUT_MARK / 2, y);
				cb.moveTo(x, y - CUT_MARK / 2);
				cb.lineTo(x, y + CUT_MARK / 2);
			}
		}
		cb.stroke();
		cb.restoreState();
	}

}
