package ch.paynesh.pos.floorplan;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.data.Offset.offset;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

import org.junit.jupiter.api.Test;
import org.openpdf.text.pdf.PdfReader;
import org.openpdf.text.pdf.parser.PdfTextExtractor;

import ch.paynesh.pos.floorplan.FloorPlan.Element;
import ch.paynesh.pos.floorplan.FloorPlan.Kind;
import ch.paynesh.pos.floorplan.FloorPlan.Shape;
import ch.paynesh.pos.floorplan.FloorPlan.Table;
import ch.paynesh.pos.floorplan.FloorPlan.Zone;
import ch.paynesh.pos.invoice.PdfFonts;

/** Change export-floor-plan-pdf, designs D3, D5, and D7, tasks 1.3, 1.4, and 6.1. */
class FloorPlanPdfTest {

	private static FloorPlan sample() {
		return new FloorPlan(30, 20,
				List.of(new Table(1, "12", "Fenster", 3L, true, 2, 2, 3, 3, Shape.ROUND),
						new Table(2, "5", null, null, true, 8, 2, 2, 2, Shape.RECT),
						new Table(3, "7", "Stammtisch beim grossen Kachelofen", 3L, true, 2, 8, 2, 1, Shape.RECT),
						new Table(4, "100", "Ecke", 4L, true, 12, 12, 1, 1, Shape.ROUND)),
				List.of(new Zone(3, "Terrasse", 1, 1, 6, 10)),
				List.of(new Element(1, Kind.WALL, 0, 0, 30, 1, null), new Element(2, Kind.BAR, 20, 4, 8, 2, "Bar"),
						new Element(3, Kind.ENTRANCE, 26, 18, 4, 2, null),
						new Element(4, Kind.LABEL, 12, 16, 6, 2, "Küche")));
	}

	private static String text(byte[] pdf) throws Exception {
		return new PdfTextExtractor(new PdfReader(pdf)).getTextFromPage(1);
	}

	private static FloorPlan empty(int width, int height) {
		return new FloorPlan(width, height, List.of(), List.of(), List.of());
	}

	@Test
	void onePageOfTheChosenSizeTurnedForAWidePlan() throws Exception {
		for (var paper : Paper.values()) {
			// The 30 × 20 sample is wide: landscape.
			var reader = new PdfReader(FloorPlanPdf.render(sample(), paper, "Café Nesh – Tischplan", "Eingang"));
			assertThat(reader.getNumberOfPages()).isEqualTo(1);
			var size = reader.getPageSize(1);
			assertThat(size.getWidth()).isEqualTo(paper.size().getHeight(), offset(0.5f));
			assertThat(size.getHeight()).isEqualTo(paper.size().getWidth(), offset(0.5f));
			assertThat(reader.getPageRotation(1)).isZero();

			var tall = new PdfReader(FloorPlanPdf.render(empty(20, 40), paper, "T", "E")).getPageSize(1);
			assertThat(tall.getWidth()).isEqualTo(paper.size().getWidth(), offset(0.5f));
			assertThat(tall.getHeight()).isEqualTo(paper.size().getHeight(), offset(0.5f));
		}
		assertThat(Paper.A4.size().getWidth()).isEqualTo(595f, offset(1f));
		assertThat(Paper.A3.size().getWidth()).isEqualTo(842f, offset(1f));
		assertThat(Paper.A2.size().getWidth()).isEqualTo(1191f, offset(1f));
	}

	@Test
	void showsTitleTablesZonesAndDecoration() throws Exception {
		String text = text(FloorPlanPdf.render(sample(), Paper.A4, "Café Nesh – Tischplan", "Eingang"));

		assertThat(text).contains("Café Nesh – Tischplan", "12", "Fenster", "5", "100", "Terrasse", "Bar", "Küche",
				"Eingang");
	}

	@Test
	void entranceWithTextShowsItsText() throws Exception {
		var plan = new FloorPlan(10, 10, List.of(), List.of(),
				List.of(new Element(1, Kind.ENTRANCE, 0, 0, 4, 2, "Hof")));

		String text = text(FloorPlanPdf.render(plan, Paper.A4, "T", "Entrée"));

		assertThat(text).contains("Hof").doesNotContain("Entrée");
	}

	@Test
	void widePlanOnALandscapePageFillsTheHeight() {
		var layout = FloorPlanPdf.layout(sample(), Paper.A4);
		float shortSide = Paper.A4.size().getWidth();
		float longSide = Paper.A4.size().getHeight();

		assertThat(layout.landscape()).isTrue();
		assertThat(layout.pageWidth()).isEqualTo(longSide);
		var plan = layout.plan(sample());
		assertThat(plan.w() / plan.h()).isEqualTo(1.5f, offset(0.001f));
		assertThat(plan.top()).isEqualTo(shortSide - (0.05f + 0.035f + 0.02f) * shortSide, offset(0.01f));
		assertThat(plan.y()).isEqualTo(0.05f * shortSide, offset(0.01f));
		assertThat(plan.centerX()).isEqualTo(longSide / 2, offset(0.01f));
		assertThat(plan.w()).isLessThanOrEqualTo(0.9f * longSide + 0.01f);
		// Larger than on the portrait page, where the width (0.9 of the short side) would limit it.
		assertThat(plan.w()).isGreaterThan(0.9f * shortSide * 1.3f);
	}

	@Test
	void squarePlanStaysPortraitAndFillsTheWidth() {
		var square = empty(30, 30);
		var layout = FloorPlanPdf.layout(square, Paper.A4);
		float width = Paper.A4.size().getWidth();

		assertThat(layout.landscape()).isFalse();
		var plan = layout.plan(square);
		assertThat(plan.w()).isEqualTo(0.9f * width, offset(0.01f));
		assertThat(plan.x()).isEqualTo(0.05f * width, offset(0.01f));
	}

	@Test
	void tallPlanFillsTheHeightCentered() {
		var tall = empty(20, 40);
		var layout = FloorPlanPdf.layout(tall, Paper.A3);
		assertThat(layout.landscape()).isFalse();
		float width = Paper.A3.size().getWidth();
		float height = Paper.A3.size().getHeight();

		var plan = layout.plan(tall);
		assertThat(plan.y()).isEqualTo(0.05f * width, offset(0.01f));
		assertThat(plan.h() / plan.w()).isEqualTo(2f, offset(0.001f));
		assertThat(plan.centerX()).isEqualTo(width / 2, offset(0.01f));
		assertThat(plan.top()).isLessThan(height);
	}

	@Test
	void a2IsTwiceA4() {
		assertThat(FloorPlanPdf.layout(sample(), Paper.A2).landscape()).isTrue();
		var a4 = FloorPlanPdf.layout(sample(), Paper.A4).box(2, 2, 3, 3);
		var a2 = FloorPlanPdf.layout(sample(), Paper.A2).box(2, 2, 3, 3);
		// OpenPDF's A2 is 1191 × 1684 pt against 595 × 842 for A4 (rounded millimetres), so allow 0.2 %.
		float ratio = Paper.A2.size().getWidth() / Paper.A4.size().getWidth();
		assertThat(ratio).isEqualTo(2f, offset(0.004f));
		assertThat(a2.x()).isEqualTo(a4.x() * ratio, offset(1f));
		assertThat(a2.y()).isEqualTo(a4.y() * ratio, offset(1f));
		assertThat(a2.w()).isEqualTo(a4.w() * ratio, offset(0.05f));
		assertThat(a2.h()).isEqualTo(a4.h() * ratio, offset(0.05f));
		assertThat(FloorPlanPdf.layout(sample(), Paper.A2).cell())
			.isEqualTo(FloorPlanPdf.layout(sample(), Paper.A4).cell() * ratio, offset(0.01f));
	}

	@Test
	void longTextsShrinkThenEndWithEllipsis() {
		var font = PdfFonts.regular();
		var fits = FloorPlanPdf.fit(font, "Bar", 10, 100);
		assertThat(fits).isEqualTo(new FloorPlanPdf.Fitted("Bar", 10));

		float width = font.getWidthPoint("Fenster", 10);
		var shrunk = FloorPlanPdf.fit(font, "Fenster", 10, width * 0.8f);
		assertThat(shrunk.text()).isEqualTo("Fenster");
		assertThat(shrunk.size()).isEqualTo(8f, offset(0.01f));

		var cut = FloorPlanPdf.fit(font, "Stammtisch beim grossen Kachelofen", 10, 40);
		assertThat(cut.text()).endsWith("…").startsWith("Stamm");
		assertThat(cut.size()).isEqualTo(6f, offset(0.01f));
		assertThat(font.getWidthPoint(cut.text(), cut.size())).isLessThanOrEqualTo(40);
	}

	/** Task 1.4: writes the sample to {@code target/floor-plan-*.pdf} for a look. */
	@Test
	void writesSamplesForVisualCheck() throws Exception {
		for (var paper : List.of(Paper.A4, Paper.A2)) {
			Path file = Path.of("target", "floor-plan-" + paper + ".pdf");
			Files.createDirectories(file.getParent());
			Files.write(file, FloorPlanPdf.render(sample(), paper, "Café Nesh – Tischplan", "Eingang"));
			assertThat(file).isNotEmptyFile();
		}
		var tall = new FloorPlan(12, 20, List.of(new Table(1, "1", "Fenster", 2L, true, 1, 1, 2, 2, Shape.ROUND)),
				List.of(), List.of(new Element(1, Kind.ENTRANCE, 4, 18, 4, 2, null)));
		Files.write(Path.of("target", "floor-plan-tall-A4.pdf"), FloorPlanPdf.render(tall, Paper.A4, "Café Nesh – Tischplan", "Eingang"));
	}

}
