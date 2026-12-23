package ch.paynesh.pos.floorplan;

import java.io.ByteArrayOutputStream;

import org.openpdf.text.Document;
import org.openpdf.text.Rectangle;
import org.openpdf.text.pdf.BaseFont;
import org.openpdf.text.pdf.PdfContentByte;
import org.openpdf.text.pdf.PdfWriter;

import ch.paynesh.pos.invoice.PdfFonts;

/**
 * The floor plan on one page (change export-floor-plan-pdf, designs D3, D5, and D7): a title line, then the plan as
 * vector graphics, scaled to the largest size that fits, centered horizontally and aligned to the top. The page is
 * portrait or landscape, whichever shows the plan larger. All sizes are fractions of the short page side or of the
 * cell size, so a larger paper gives the same layout, only larger.
 */
public final class FloorPlanPdf {

	static final float MARGIN = 0.05f;

	static final float TITLE = 0.035f;

	static final float TITLE_GAP = 0.02f;

	/** Text sizes relative to the cell, the app's sizes at 40 px per cell. */
	static final float NUMBER = 0.45f;

	static final float TEXT = 0.35f;

	static final float LABEL = 0.4f;

	/** How far a text shrinks before it is cut with "…". */
	static final float MIN_SHRINK = 0.6f;

	private static final String ELLIPSIS = "…";

	private FloorPlanPdf() {
	}

	/** A box in PDF points: lower left corner, width, and height. */
	record Box(float x, float y, float w, float h) {

		float centerX() {
			return x + w / 2;
		}

		float centerY() {
			return y + h / 2;
		}

		float top() {
			return y + h;
		}

		Box inset(float d) {
			return new Box(x + d, y + d, w - 2 * d, h - 2 * d);
		}

	}

	/**
	 * Where the plan goes on the page: the page size (landscape if wider than high), {@code cell} points per grid cell, {@code left} and {@code top} the top left
	 * corner of the plan area, {@code titleBaseline} the baseline of the centered title.
	 */
	record Layout(float pageWidth, float pageHeight, float cell, float left, float top, float titleSize,
			float titleBaseline) {

		boolean landscape() {
			return pageWidth > pageHeight;
		}

		Box plan(FloorPlan plan) {
			return box(0, 0, plan.width(), plan.height());
		}

		/** The box of grid cells {@code x, y, w, h}; the grid starts top left, PDF coordinates bottom left. */
		Box box(int x, int y, int w, int h) {
			return new Box(left + x * cell, top - (y + h) * cell, w * cell, h * cell);
		}

	}

	/** The layout on the orientation that gives the larger cell; on a tie portrait (design D7). */
	static Layout layout(FloorPlan plan, Paper paper) {
		Rectangle portrait = paper.size();
		Layout upright = layout(plan, portrait.getWidth(), portrait.getHeight());
		Layout landscape = layout(plan, portrait.getHeight(), portrait.getWidth());
		return landscape.cell() > upright.cell() ? landscape : upright;
	}

	private static Layout layout(FloorPlan plan, float width, float height) {
		float side = Math.min(width, height);
		float margin = MARGIN * side;
		float title = TITLE * side;
		float gap = TITLE_GAP * side;
		float available = width - 2 * margin;
		float availableHeight = height - 2 * margin - title - gap;
		float cell = Math.min(available / plan.width(), availableHeight / plan.height());
		float left = (width - cell * plan.width()) / 2;
		float top = height - margin - title - gap;
		float titleBaseline = height - margin - PdfFonts.bold().getFontDescriptor(BaseFont.ASCENT, title);
		return new Layout(width, height, cell, left, top, title, titleBaseline);
	}

	public static byte[] render(FloorPlan plan, Paper paper, String title, String entranceLabel) {
		var out = new ByteArrayOutputStream();
		Layout layout = layout(plan, paper);
		Rectangle page = new Rectangle(layout.pageWidth(), layout.pageHeight());
		try (var document = new Document(page, 0, 0, 0, 0)) {
			PdfWriter writer = PdfWriter.getInstance(document, out);
			document.open();
			PdfContentByte cb = writer.getDirectContent();
			float margin = MARGIN * Math.min(layout.pageWidth(), layout.pageHeight());
			text(cb, PdfFonts.bold(), layout.titleSize(), FloorPlanColors.LABEL, layout.pageWidth() / 2,
					layout.titleBaseline(), title, layout.pageWidth() - 2 * margin);
			drawPlan(cb, plan, layout, entranceLabel);
			writer.setPageEmpty(false);
		}
		return out.toByteArray();
	}

	private static void drawPlan(PdfContentByte cb, FloorPlan plan, Layout layout, String entranceLabel) {
		float s = layout.cell();
		Box area = layout.plan(plan);
		cb.saveState();
		cb.rectangle(area.x(), area.y(), area.w(), area.h());
		cb.clip();
		cb.newPath();
		for (var z : plan.zones()) {
			zone(cb, z, layout.box(z.x(), z.y(), z.w(), z.h()), s);
		}
		for (var e : plan.elements()) {
			element(cb, e, layout.box(e.x(), e.y(), e.w(), e.h()), s, entranceLabel);
		}
		for (var t : plan.tables()) {
			table(cb, t, layout.box(t.x(), t.y(), t.w(), t.h()), s);
		}
		cb.restoreState();
		cb.saveState();
		stroke(cb, FloorPlanColors.OUTLINE, s / 40);
		cb.rectangle(area.x(), area.y(), area.w(), area.h());
		cb.stroke();
		cb.restoreState();
	}

	/** Translucent-looking fill and darker border in the group color, name in the top left corner. */
	private static void zone(PdfContentByte cb, FloorPlan.Zone z, Box box, float s) {
		int color = FloorPlanColors.groupColor(z.groupId());
		float border = 2 * s / 40;
		Box inner = box.inset(border / 2);
		cb.saveState();
		fill(cb, FloorPlanColors.zoneFill(color));
		stroke(cb, FloorPlanColors.zoneBorder(color), border);
		cb.roundRectangle(inner.x(), inner.y(), inner.w(), inner.h(), 4 * s / 40);
		cb.fillStroke();
		cb.restoreState();
		float size = TEXT * s;
		float padLeft = 6 * s / 40;
		float padTop = 2 * s / 40;
		BaseFont font = PdfFonts.bold();
		Fitted name = fit(font, z.name(), size, box.w() - 2 * padLeft);
		float baseline = box.top() - padTop - font.getFontDescriptor(BaseFont.ASCENT, name.size());
		show(cb, font, name, FloorPlanColors.TEXT, PdfContentByte.ALIGN_LEFT, box.x() + padLeft, baseline);
	}

	private static void element(PdfContentByte cb, FloorPlan.Element e, Box box, float s, String entranceLabel) {
		String text = e.text();
		float pad = 4 * s / 40;
		switch (e.kind()) {
			case WALL -> {
				cb.saveState();
				fill(cb, FloorPlanColors.WALL);
				cb.rectangle(box.x(), box.y(), box.w(), box.h());
				cb.fill();
				cb.restoreState();
				centered(cb, PdfFonts.regular(), TEXT * s, FloorPlanColors.WHITE, box, text, box.w() - 2 * pad);
			}
			case BAR -> {
				float border = s / 40;
				Box inner = box.inset(border / 2);
				cb.saveState();
				fill(cb, FloorPlanColors.BAR);
				stroke(cb, FloorPlanColors.BAR_BORDER, border);
				cb.roundRectangle(inner.x(), inner.y(), inner.w(), inner.h(), 4 * s / 40);
				cb.fillStroke();
				cb.restoreState();
				centered(cb, PdfFonts.regular(), TEXT * s, FloorPlanColors.TEXT, box, text, box.w() - 2 * pad);
			}
			case ENTRANCE -> {
				float border = 2 * s / 40;
				Box inner = box.inset(border / 2);
				cb.saveState();
				stroke(cb, FloorPlanColors.ENTRANCE, border);
				cb.roundRectangle(inner.x(), inner.y(), inner.w(), inner.h(), 4 * s / 40);
				cb.stroke();
				cb.restoreState();
				String label = text == null || text.isBlank() ? entranceLabel : text;
				centered(cb, PdfFonts.regular(), TEXT * s, FloorPlanColors.ENTRANCE, box, label, box.w() - 2 * pad);
			}
			case LABEL -> centered(cb, PdfFonts.bold(), LABEL * s, FloorPlanColors.LABEL, box, text, box.w());
		}
	}

	/** Round or rectangular in the group color, number in bold and the name below it, centered together. */
	private static void table(PdfContentByte cb, FloorPlan.Table t, Box box, float s) {
		int color = FloorPlanColors.groupColor(t.groupId());
		int textColor = t.groupId() == null ? FloorPlanColors.LABEL : FloorPlanColors.TEXT;
		Box shape = box.inset(3 * s / 40);
		cb.saveState();
		fill(cb, color);
		stroke(cb, FloorPlanColors.mix(color, textColor, 0.4), s / 40);
		if (t.shape() == FloorPlan.Shape.ROUND) {
			cb.ellipse(shape.x(), shape.y(), shape.x() + shape.w(), shape.top());
		}
		else {
			cb.roundRectangle(shape.x(), shape.y(), shape.w(), shape.h(), 6 * s / 40);
		}
		cb.fillStroke();
		cb.restoreState();

		// Inside an ellipse the usable width is smaller; the app's padding is 4 px per side.
		float maxWidth = t.shape() == FloorPlan.Shape.ROUND ? shape.w() * 0.75f : shape.w() - 8 * s / 40;
		float maxHeight = shape.h() * (t.shape() == FloorPlan.Shape.ROUND ? 0.8f : 0.9f);
		BaseFont bold = PdfFonts.bold();
		BaseFont regular = PdfFonts.regular();
		boolean hasName = t.name() != null && !t.name().isBlank();
		float numberSize = NUMBER * s;
		float nameSize = TEXT * s;
		float height = lineHeight(bold, numberSize) + (hasName ? lineHeight(regular, nameSize) : 0);
		if (height > maxHeight) {
			// Like the app's FittedBox: the whole block shrinks to the table's height.
			float factor = maxHeight / height;
			numberSize *= factor;
			nameSize *= factor;
			height = maxHeight;
		}
		float lineTop = shape.centerY() + height / 2;
		Fitted number = fit(bold, t.number(), numberSize, maxWidth);
		lineTop = line(cb, bold, number, textColor, shape.centerX(), lineTop, numberSize);
		if (hasName) {
			line(cb, regular, fit(regular, t.name(), nameSize, maxWidth), textColor, shape.centerX(), lineTop,
					nameSize);
		}
	}

	/** Shows a centered line below {@code lineTop} in a line of {@code lineSize}; returns the next line's top. */
	private static float line(PdfContentByte cb, BaseFont font, Fitted text, int color, float centerX, float lineTop,
			float lineSize) {
		float ascent = font.getFontDescriptor(BaseFont.ASCENT, lineSize);
		float lineHeight = lineHeight(font, lineSize);
		// A shrunk text stays on the baseline of its line.
		show(cb, font, text, color, PdfContentByte.ALIGN_CENTER, centerX, lineTop - ascent);
		return lineTop - lineHeight;
	}

	private static float lineHeight(BaseFont font, float size) {
		return font.getFontDescriptor(BaseFont.ASCENT, size) - font.getFontDescriptor(BaseFont.DESCENT, size);
	}

	/** One line centered in {@code box} both ways; nothing if {@code text} is empty. */
	private static void centered(PdfContentByte cb, BaseFont font, float size, int color, Box box, String text,
			float maxWidth) {
		if (text == null || text.isBlank()) {
			return;
		}
		Fitted fitted = fit(font, text, size, maxWidth);
		float ascent = font.getFontDescriptor(BaseFont.ASCENT, fitted.size());
		float descent = font.getFontDescriptor(BaseFont.DESCENT, fitted.size());
		float baseline = box.centerY() - (ascent + descent) / 2;
		show(cb, font, fitted, color, PdfContentByte.ALIGN_CENTER, box.centerX(), baseline);
	}

	private static void text(PdfContentByte cb, BaseFont font, float size, int color, float x, float baseline,
			String text, float maxWidth) {
		if (text == null || text.isBlank()) {
			return;
		}
		show(cb, font, fit(font, text, size, maxWidth), color, PdfContentByte.ALIGN_CENTER, x, baseline);
	}

	/** A text and its size after fitting. */
	record Fitted(String text, float size) {
	}

	/**
	 * {@code text} at {@code size} if it fits {@code maxWidth}; else shrunk down to {@link #MIN_SHRINK} of the size;
	 * else at that size and cut with "…".
	 */
	static Fitted fit(BaseFont font, String text, float size, float maxWidth) {
		float width = font.getWidthPoint(text, size);
		if (width <= maxWidth) {
			return new Fitted(text, size);
		}
		float shrunk = size * maxWidth / width;
		if (shrunk >= size * MIN_SHRINK) {
			return new Fitted(text, shrunk);
		}
		float min = size * MIN_SHRINK;
		int end = text.length();
		while (end > 0 && font.getWidthPoint(text.substring(0, end).stripTrailing() + ELLIPSIS, min) > maxWidth) {
			end--;
		}
		return new Fitted(text.substring(0, end).stripTrailing() + ELLIPSIS, min);
	}

	private static void show(PdfContentByte cb, BaseFont font, Fitted text, int color, int align, float x,
			float baseline) {
		if (text.text().isEmpty()) {
			return;
		}
		cb.saveState();
		cb.beginText();
		fill(cb, color);
		cb.setFontAndSize(font, text.size());
		cb.showTextAligned(align, text.text(), x, baseline, 0);
		cb.endText();
		cb.restoreState();
	}

	private static void fill(PdfContentByte cb, int rgb) {
		cb.setRGBColorFill(FloorPlanColors.red(rgb), FloorPlanColors.green(rgb), FloorPlanColors.blue(rgb));
	}

	private static void stroke(PdfContentByte cb, int rgb, float width) {
		cb.setRGBColorStroke(FloorPlanColors.red(rgb), FloorPlanColors.green(rgb), FloorPlanColors.blue(rgb));
		cb.setLineWidth(width);
	}

}
