package ch.paynesh.pos.qr;

import java.awt.Color;
import java.awt.Graphics2D;
import java.awt.geom.Rectangle2D;
import java.awt.image.BufferedImage;
import java.io.IOException;
import java.io.UncheckedIOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import org.openpdf.text.pdf.PdfReader;

import com.google.zxing.BinaryBitmap;
import com.google.zxing.DecodeHintType;
import com.google.zxing.NotFoundException;
import com.google.zxing.RGBLuminanceSource;
import com.google.zxing.common.HybridBinarizer;
import com.google.zxing.qrcode.QRCodeReader;
import com.google.zxing.ChecksumException;
import com.google.zxing.FormatException;

/**
 * Reads the QR codes back from a PDF page: paints the filled rectangles of the page's content stream into an image
 * and decodes it with ZXing. Enough for the vector QR codes {@link QrCardPdf} draws.
 */
public final class PdfQrCodes {

	private static final float SCALE = 3;

	private PdfQrCodes() {
	}

	/** The decoded QR texts of the 2 x 3 card cells of a page, row by row, left to right. */
	public static List<String> read(byte[] pdf, int page) {
		try {
			var reader = new PdfReader(pdf);
			var size = reader.getPageSize(page);
			String content = new String(reader.getPageContent(page), java.nio.charset.StandardCharsets.ISO_8859_1);
			int width = Math.round(size.getWidth() * SCALE);
			int height = Math.round(size.getHeight() * SCALE);
			var image = new BufferedImage(width, height, BufferedImage.TYPE_INT_RGB);
			Graphics2D g = image.createGraphics();
			g.setColor(Color.WHITE);
			g.fillRect(0, 0, width, height);
			g.setColor(Color.BLACK);
			paint(g, content, size.getHeight());
			g.dispose();
			// Decode each card cell of the 2 x 3 grid on its own; one large image with six codes confuses the reader.
			List<String> texts = new ArrayList<>();
			for (int row = 0; row < 3; row++) {
				for (int col = 0; col < 2; col++) {
					int w = width / 2, h = height / 3;
					int[] pixels = image.getRGB(col * w, row * h, w, h, null, 0, w);
					var bitmap = new BinaryBitmap(new HybridBinarizer(new RGBLuminanceSource(w, h, pixels)));
					try {
						texts.add(new QRCodeReader().decode(bitmap, Map.of(DecodeHintType.TRY_HARDER, Boolean.TRUE))
							.getText());
					}
					catch (NotFoundException | ChecksumException | FormatException ex) {
						// an empty cell
					}
				}
			}
			return texts;
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
	}

	public static int pages(byte[] pdf) {
		try {
			return new PdfReader(pdf).getNumberOfPages();
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
	}

	private static void paint(Graphics2D g, String content, float pageHeight) {
		List<Rectangle2D> path = new ArrayList<>();
		List<Float> numbers = new ArrayList<>();
		boolean inText = false;
		for (String token : content.split("\\s+")) {
			if (token.isEmpty()) {
				continue;
			}
			if (token.equals("BT")) {
				inText = true;
				continue;
			}
			if (token.equals("ET")) {
				inText = false;
				numbers.clear();
				continue;
			}
			if (inText) {
				continue;
			}
			try {
				numbers.add(Float.parseFloat(token));
				continue;
			}
			catch (NumberFormatException ex) {
				// an operator
			}
			switch (token) {
				case "re" -> {
					int n = numbers.size();
					float x = numbers.get(n - 4), y = numbers.get(n - 3), w = numbers.get(n - 2), h = numbers.get(n - 1);
					// Edges rounded outwards to whole pixels, so adjacent modules leave no hairline gaps.
					int left = (int) Math.floor(x * SCALE), right = (int) Math.ceil((x + w) * SCALE);
					int top = (int) Math.floor((pageHeight - y - h) * SCALE);
					int bottom = (int) Math.ceil((pageHeight - y) * SCALE);
					path.add(new Rectangle2D.Float(left, top, right - left, bottom - top));
				}
				case "f", "F", "f*", "B", "b" -> {
					path.forEach(g::fill);
					path.clear();
				}
				case "n", "S", "s" -> path.clear();
				default -> {
				}
			}
			numbers.clear();
		}
	}

}
