package ch.paynesh.pos.floorplan;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.catchThrowableOfType;

import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import ch.paynesh.pos.common.ApiException;
import ch.paynesh.pos.floorplan.FloorPlanUpdate.ElementPlacement;
import ch.paynesh.pos.floorplan.FloorPlanUpdate.TablePlacement;
import ch.paynesh.pos.floorplan.FloorPlanUpdate.ZonePlacement;
import ch.paynesh.pos.support.IntegrationTest;

/** Spec floor-plan, validation and whole-plan replace (change add-floor-plan, task 2.1). */
class FloorPlanServiceTest extends IntegrationTest {

	@Autowired
	private FloorPlanService service;

	private long t12;

	private long t5;

	private long inactive;

	private long terrace;

	@BeforeEach
	void data() {
		terrace = jdbc.sql("INSERT INTO table_group (name) VALUES ('Terrace') RETURNING id").query(Long.class).single();
		t12 = table("12", null, true);
		t5 = table("5", terrace, true);
		inactive = table("T1", terrace, false);
		// The starting plan, which an invalid save must leave as it is.
		service.save(new FloorPlanUpdate(30, 20, List.of(rect(t12, 4, 2, 2, 1)), List.of(new ZonePlacement(terrace, 20, 0, 10, 10)),
				List.of(new ElementPlacement("WALL", 0, 0, 30, 1, null))));
	}

	@Test
	void emptyPlanAtStart() {
		jdbc.sql("UPDATE dining_table SET plan_x = NULL, plan_y = NULL, plan_w = NULL, plan_h = NULL, plan_shape = NULL")
			.update();
		jdbc.sql("UPDATE table_group SET plan_x = NULL, plan_y = NULL, plan_w = NULL, plan_h = NULL").update();
		jdbc.sql("DELETE FROM floor_plan_element").update();
		FloorPlan plan = service.forWaiters();
		assertThat(plan.width()).isEqualTo(30);
		assertThat(plan.height()).isEqualTo(20);
		assertThat(plan.isEmpty()).isTrue();
	}

	@Test
	void sizeOutOfRangeIsRejected() {
		for (int[] size : new int[][] { { 9, 20 }, { 101, 20 }, { 30, 9 }, { 30, 101 } }) {
			ApiException ex = rejected(new FloorPlanUpdate(size[0], size[1], List.of(), List.of(), List.of()));
			assertThat(ex.fieldErrors()).containsKey(size[0] == 30 ? "height" : "width");
		}
		assertUnchanged();
		assertThat(rejected(new FloorPlanUpdate(null, 20, null, null, null)).fieldErrors()).containsKey("width");
	}

	@Test
	void tableOutOfBoundsIsRejectedNamingTheTable() {
		ApiException ex = rejected(update(30, 20, rect(t5, 1, 1, 1, 1), rect(t12, 29, 0, 3, 1)));
		assertThat(ex.fieldErrors()).containsOnlyKeys("tables[1]");
		assertThat(ex.fieldErrors().get("tables[1]").key()).isEqualTo("validation.floorPlan.table.outside");
		assertThat(ex.fieldErrors().get("tables[1]").args()).containsExactly("12");
		assertThat(rejected(update(30, 20, rect(t12, -1, 0, 1, 1))).fieldErrors()).containsKey("tables[0]");
		assertThat(rejected(update(30, 20, rect(t12, 0, 19, 1, 2))).fieldErrors()).containsKey("tables[0]");
		assertUnchanged();
	}

	@Test
	void tableSizeAndShapeAreChecked() {
		assertThat(rejected(update(30, 20, rect(t12, 0, 0, 11, 1))).fieldErrors().get("tables[0]").key())
			.isEqualTo("validation.floorPlan.table.size");
		assertThat(rejected(update(30, 20, rect(t12, 0, 0, 0, 1))).fieldErrors()).containsKey("tables[0]");
		assertThat(rejected(update(30, 20, new TablePlacement(t12, 0, 0, 1, 1, "OVAL"))).fieldErrors().get("tables[0]")
			.key()).isEqualTo("validation.floorPlan.table.shape");
		assertUnchanged();
	}

	@Test
	void shrinkingPastAPlacedTableIsRejected() {
		service.save(update(40, 20, rect(t12, 35, 2, 2, 1)));
		ApiException ex = rejected(update(30, 20, rect(t12, 35, 2, 2, 1)));
		assertThat(ex.fieldErrors().get("tables[0]").args()).containsExactly("12");
		assertThat(service.forAdmin().width()).isEqualTo(40);
	}

	@Test
	void unknownOrDuplicateTableIsRejected() {
		assertThat(rejected(update(30, 20, rect(999, 0, 0, 1, 1))).fieldErrors().get("tables[0]").key())
			.isEqualTo("validation.floorPlan.table.unknown");
		ApiException dup = rejected(update(30, 20, rect(t12, 0, 0, 1, 1), rect(t12, 5, 5, 1, 1)));
		assertThat(dup.fieldErrors().get("tables[1]").key()).isEqualTo("validation.floorPlan.table.duplicate");
		assertThat(dup.fieldErrors().get("tables[1]").args()).containsExactly("12");
		List<TablePlacement> withNull = new ArrayList<>();
		withNull.add(null);
		assertThat(rejected(new FloorPlanUpdate(30, 20, withNull, List.of(), List.of())).fieldErrors())
			.containsKey("tables[0]");
		assertUnchanged();
	}

	@Test
	void unknownOrDuplicateGroupIsRejected() {
		assertThat(rejected(zones(new ZonePlacement(999L, 0, 0, 2, 2))).fieldErrors().get("zones[0]").key())
			.isEqualTo("validation.floorPlan.zone.unknown");
		ApiException dup = rejected(zones(new ZonePlacement(terrace, 0, 0, 2, 2), new ZonePlacement(terrace, 4, 4, 2, 2)));
		assertThat(dup.fieldErrors().get("zones[1]").key()).isEqualTo("validation.floorPlan.zone.duplicate");
		assertThat(dup.fieldErrors().get("zones[1]").args()).containsExactly("Terrace");
		ApiException outside = rejected(zones(new ZonePlacement(terrace, 25, 0, 10, 10)));
		assertThat(outside.fieldErrors().get("zones[0]").args()).containsExactly("Terrace");
		assertUnchanged();
	}

	@Test
	void labelTextIsChecked() {
		assertThat(rejected(elements(new ElementPlacement("LABEL", 0, 0, 3, 1, "  "))).fieldErrors().get("elements[0]")
			.key()).isEqualTo("validation.floorPlan.element.textRequired");
		assertThat(rejected(elements(new ElementPlacement("BAR", 0, 0, 3, 1, "x".repeat(41)))).fieldErrors()
			.get("elements[0]")
			.key()).isEqualTo("validation.floorPlan.element.textLength");
		assertThat(rejected(elements(new ElementPlacement("SOFA", 0, 0, 3, 1, null))).fieldErrors().get("elements[0]")
			.key()).isEqualTo("validation.floorPlan.element.kind");
		assertThat(rejected(elements(new ElementPlacement("WALL", 0, 0, 31, 1, null))).fieldErrors().get("elements[0]")
			.key()).isEqualTo("validation.floorPlan.element.outside");
		assertUnchanged();
		service.save(elements(new ElementPlacement("LABEL", 0, 0, 3, 1, "x".repeat(40))));
		assertThat(service.forAdmin().elements()).extracting(FloorPlan.Element::text).containsExactly("x".repeat(40));
	}

	@Test
	void validSaveReplacesTheWholePlan() {
		FloorPlan saved = service.save(new FloorPlanUpdate(40, 25,
				List.of(new TablePlacement(t5, 10, 6, 1, 1, "ROUND"), rect(inactive, 22, 2, 2, 2)), List.of(),
				List.of(new ElementPlacement("BAR", 0, 24, 6, 1, " Bar "), new ElementPlacement("ENTRANCE", 39, 10, 1, 2, ""))));
		assertThat(saved.width()).isEqualTo(40);
		assertThat(saved.height()).isEqualTo(25);
		assertThat(saved.tables()).extracting(FloorPlan.Table::number, FloorPlan.Table::x, FloorPlan.Table::y,
				FloorPlan.Table::shape, FloorPlan.Table::active)
			.containsExactlyInAnyOrder(org.assertj.core.groups.Tuple.tuple("5", 10, 6, FloorPlan.Shape.ROUND, true),
					org.assertj.core.groups.Tuple.tuple("T1", 22, 2, FloorPlan.Shape.RECT, false));
		// Table 12 is not listed, so it is no longer placed; the zone is gone; the elements are replaced.
		assertThat(saved.zones()).isEmpty();
		assertThat(saved.elements()).extracting(FloorPlan.Element::kind, FloorPlan.Element::text)
			.containsExactly(org.assertj.core.groups.Tuple.tuple(FloorPlan.Kind.BAR, "Bar"),
					org.assertj.core.groups.Tuple.tuple(FloorPlan.Kind.ENTRANCE, null));
		// Placing never changes the table itself.
		assertThat(jdbc.sql("SELECT group_id FROM dining_table WHERE id = ?").param(t5).query(Long.class).single())
			.isEqualTo(terrace);
		// Waiters do not see the inactive table.
		assertThat(service.forWaiters().tables()).extracting(FloorPlan.Table::number).containsExactly("5");
	}

	@Test
	void tableOutsideItsGroupZoneIsAllowed() {
		service.save(new FloorPlanUpdate(30, 20, List.of(rect(t5, 0, 0, 1, 1)), List.of(new ZonePlacement(terrace, 20, 0, 10, 10)),
				List.of()));
		assertThat(service.forWaiters().tables()).extracting(FloorPlan.Table::groupId).containsExactly(terrace);
	}

	// --- helpers

	private void assertUnchanged() {
		FloorPlan plan = service.forAdmin();
		assertThat(plan.width()).isEqualTo(30);
		assertThat(plan.height()).isEqualTo(20);
		assertThat(plan.tables()).extracting(FloorPlan.Table::id, FloorPlan.Table::x)
			.containsExactly(org.assertj.core.groups.Tuple.tuple(t12, 4));
		assertThat(plan.zones()).extracting(FloorPlan.Zone::groupId).containsExactly(terrace);
		assertThat(plan.elements()).extracting(FloorPlan.Element::kind).containsExactly(FloorPlan.Kind.WALL);
	}

	private ApiException rejected(FloorPlanUpdate update) {
		ApiException ex = catchThrowableOfType(ApiException.class, () -> service.save(update));
		assertThat(ex).isNotNull();
		assertThat(ex.status().value()).isEqualTo(400);
		return ex;
	}

	private long table(String number, Long group, boolean active) {
		return jdbc.sql("INSERT INTO dining_table (number, group_id, active) VALUES (?, ?, ?) RETURNING id")
			.params(number, group, active)
			.query(Long.class)
			.single();
	}

	private static TablePlacement rect(long id, int x, int y, int w, int h) {
		return new TablePlacement(id, x, y, w, h, "RECT");
	}

	private static FloorPlanUpdate update(int width, int height, TablePlacement... tables) {
		return new FloorPlanUpdate(width, height, List.of(tables), List.of(), List.of());
	}

	private static FloorPlanUpdate zones(ZonePlacement... zones) {
		return new FloorPlanUpdate(30, 20, List.of(), List.of(zones), List.of());
	}

	private static FloorPlanUpdate elements(ElementPlacement... elements) {
		return new FloorPlanUpdate(30, 20, List.of(), List.of(), List.of(elements));
	}

}
