package ch.paynesh.pos.floorplan;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.settings.RequiresFeature;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/** The read-only floor plan for waiters (spec floor-plan, "Floor plan for waiters"). */
@RestController
@RequiresFeature(Feature.TABLES)
@Tag(name = "Tables")
public class FloorPlanController {

	private final FloorPlanService service;

	public FloorPlanController(FloorPlanService service) {
		this.service = service;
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

}
