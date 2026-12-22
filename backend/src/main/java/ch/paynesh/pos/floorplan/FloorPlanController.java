package ch.paynesh.pos.floorplan;

import java.util.Arrays;
import java.util.List;

import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import ch.paynesh.pos.common.ApiException;
import ch.paynesh.pos.common.PdfDownloads;
import ch.paynesh.pos.common.Texts;
import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.settings.RequiresFeature;
import ch.paynesh.pos.settings.Settings;
import ch.paynesh.pos.settings.SettingsService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * The read-only floor plan for waiters (spec floor-plan, "Floor plan for waiters") and its PDF export (change
 * export-floor-plan-pdf).
 */
@RestController
@RequiresFeature(Feature.TABLES)
@Tag(name = "Tables")
public class FloorPlanController {

	private final FloorPlanService service;

	private final SettingsService settings;

	private final Texts texts;

	public FloorPlanController(FloorPlanService service, SettingsService settings, Texts texts) {
		this.service = service;
		this.settings = settings;
		this.texts = texts;
	}

	/** {@code shape} is {@code ROUND} or {@code RECT}; {@code groupId} is null for ungrouped tables. */
	public record PlanTableView(long id, String number, String name, Long groupId, int x, int y, int w, int h,
			FloorPlan.Shape shape) {
	}

	public record PlanZoneView(long groupId, String name, int x, int y, int w, int h) {

		static PlanZoneView of(FloorPlan.Zone z) {
			return new PlanZoneView(z.groupId(), z.name(), z.x(), z.y(), z.w(), z.h());
		}

	}

	public record PlanElementView(long id, FloorPlan.Kind kind, int x, int y, int w, int h, String text) {

		static PlanElementView of(FloorPlan.Element e) {
			return new PlanElementView(e.id(), e.kind(), e.x(), e.y(), e.w(), e.h(), e.text());
		}

	}

	/** Width and height in grid cells; positions and sizes of all items too. */
	public record FloorPlanView(int width, int height, List<PlanTableView> tables, List<PlanZoneView> zones,
			List<PlanElementView> elements) {
	}

	@GetMapping("/floor-plan")
	@Operation(summary = "The floor plan with the active placed tables, group zones, and decoration",
			description = "Grid cells, not pixels. Inactive tables are left out.")
	public FloorPlanView get() {
		FloorPlan p = service.forWaiters();
		return new FloorPlanView(p.width(), p.height(),
				p.tables()
					.stream()
					.map(t -> new PlanTableView(t.id(), t.number(), t.name(), t.groupId(), t.x(), t.y(), t.w(), t.h(),
							t.shape()))
					.toList(),
				p.zones().stream().map(PlanZoneView::of).toList(),
				p.elements().stream().map(PlanElementView::of).toList());
	}

	@GetMapping(path = "/floor-plan.pdf", produces = MediaType.APPLICATION_PDF_VALUE)
	@Operation(summary = "The floor plan as a PDF to print",
			description = "One page of the chosen paper size, portrait or landscape, whichever shows the plan larger, "
					+ "with the plan the waiters see (inactive tables left out), scaled to fit below a title line with "
					+ "the business name. Named in the installation language, e.g. Tischplan.pdf.")
	public ResponseEntity<byte[]> pdf(@Parameter(description = "Paper size; the orientation follows the plan",
			schema = @Schema(implementation = Paper.class, defaultValue = "A4")) @RequestParam(
					defaultValue = "A4") String paper) {
		Paper size = Arrays.stream(Paper.values())
			.filter(p -> p.name().equals(paper))
			.findFirst()
			.orElseThrow(() -> ApiException.validation("paper", "validation.floorPlan.paper"));
		FloorPlan plan = service.forWaiters();
		Settings s = settings.get();
		Language language = s.language();
		byte[] pdf = FloorPlanPdf.render(plan, size, texts.get(language, "floorPlan.title", settings.businessName(s)),
				texts.get(language, "floorPlan.entrance"));
		return PdfDownloads.of(pdf, texts.get(language, "floorPlan.fileName"));
	}

}
