package ch.paynesh.pos.floorplan;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import ch.paynesh.pos.floorplan.FloorPlanController.PlanElementView;
import ch.paynesh.pos.floorplan.FloorPlanController.PlanZoneView;
import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.settings.RequiresFeature;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;

/** The floor plan editor's data (spec floor-plan, "Save the plan as a whole"; design D2). */
@RestController
@RequiresFeature(Feature.TABLES)
@RequestMapping("/admin/floor-plan")
@Tag(name = "Admin: tables")
public class FloorPlanAdminController {

	private final FloorPlanService service;

	public FloorPlanAdminController(FloorPlanService service) {
		this.service = service;
	}

	/** Like the waiter's table, plus {@code active}; inactive tables keep their place. */
	public record AdminPlanTableView(long id, String number, String name, Long groupId, boolean active, int x, int y,
			int w, int h, FloorPlan.Shape shape) {

		static AdminPlanTableView of(FloorPlan.Table t) {
			return new AdminPlanTableView(t.id(), t.number(), t.name(), t.groupId(), t.active(), t.x(), t.y(), t.w(),
					t.h(), t.shape());
		}

	}

	public record AdminFloorPlanView(int width, int height, List<AdminPlanTableView> tables, List<PlanZoneView> zones,
			List<PlanElementView> elements) {

		static AdminFloorPlanView of(FloorPlan p) {
			return new AdminFloorPlanView(p.width(), p.height(),
					p.tables().stream().map(AdminPlanTableView::of).toList(),
					p.zones().stream().map(PlanZoneView::of).toList(),
					p.elements().stream().map(PlanElementView::of).toList());
		}

	}

	@GetMapping
	@Operation(summary = "The floor plan with all placed tables, inactive ones included")
	public AdminFloorPlanView get() {
		return AdminFloorPlanView.of(service.forAdmin());
	}

	@PutMapping
	@Operation(summary = "Replace the whole floor plan",
			description = "Sets the size (10 to 100 cells), the table placements (1 to 10 cells per side), the group "
					+ "zones, and the decoration at once, or changes nothing. Tables and groups not listed are not "
					+ "placed afterwards. Field errors use paths such as tables[3] and name the table or group.")
	public AdminFloorPlanView save(@RequestBody FloorPlanUpdate update) {
		return AdminFloorPlanView.of(service.save(update));
	}

}
