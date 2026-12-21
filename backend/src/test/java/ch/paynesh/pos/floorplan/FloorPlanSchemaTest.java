package ch.paynesh.pos.floorplan;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.util.Map;

import org.junit.jupiter.api.Test;
import org.springframework.dao.DataIntegrityViolationException;

import ch.paynesh.pos.support.IntegrationTest;

/** Change add-floor-plan, task 1.1 (design D1). */
class FloorPlanSchemaTest extends IntegrationTest {

	@Test
	void defaultPlanIsThirtyByTwenty() {
		Map<String, Object> row = jdbc.sql("SELECT id::int AS id, width::int AS width, height::int AS height FROM floor_plan")
			.query()
			.singleRow();
		assertThat(row).containsEntry("id", 1).containsEntry("width", 30).containsEntry("height", 20);
		assertThatThrownBy(() -> jdbc.sql("INSERT INTO floor_plan (id) VALUES (2)").update())
			.isInstanceOf(DataIntegrityViolationException.class);
	}

	@Test
	void partialTablePlacementIsRejected() {
		assertThatThrownBy(() -> jdbc.sql("INSERT INTO dining_table (number, plan_x, plan_y) VALUES ('1', 0, 0)").update())
			.isInstanceOf(DataIntegrityViolationException.class);
		assertThatThrownBy(() -> jdbc
			.sql("INSERT INTO dining_table (number, plan_x, plan_y, plan_w, plan_h) VALUES ('1', 0, 0, 1, 1)")
			.update()).isInstanceOf(DataIntegrityViolationException.class);
		jdbc.sql("INSERT INTO dining_table (number, plan_x, plan_y, plan_w, plan_h, plan_shape) VALUES ('1', 0, 0, 1, 1, 'ROUND')")
			.update();
		jdbc.sql("INSERT INTO dining_table (number) VALUES ('2')").update();
	}

	@Test
	void partialZoneIsRejected() {
		assertThatThrownBy(() -> jdbc.sql("INSERT INTO table_group (name, plan_x, plan_w) VALUES ('Terrace', 0, 4)").update())
			.isInstanceOf(DataIntegrityViolationException.class);
		jdbc.sql("INSERT INTO table_group (name, plan_x, plan_y, plan_w, plan_h) VALUES ('Terrace', 0, 0, 4, 4)").update();
	}

	@Test
	void deletingAGroupOrTableRemovesItsPlacement() {
		long group = jdbc.sql("""
				INSERT INTO table_group (name, plan_x, plan_y, plan_w, plan_h) VALUES ('Terrace', 0, 0, 4, 4) RETURNING id""")
			.query(Long.class)
			.single();
		jdbc.sql("""
				INSERT INTO dining_table (number, group_id, plan_x, plan_y, plan_w, plan_h, plan_shape)
				VALUES ('T1', ?, 1, 1, 1, 1, 'RECT'), ('8', NULL, 5, 5, 2, 1, 'RECT')""").param(group).update();
		jdbc.sql("DELETE FROM table_group WHERE id = ?").param(group).update();
		assertThat(jdbc.sql("SELECT count(*) FROM table_group WHERE plan_x IS NOT NULL").query(Long.class).single()).isZero();
		// The group's table keeps its place, now without a group.
		assertThat(jdbc.sql("SELECT plan_x FROM dining_table WHERE number = 'T1' AND group_id IS NULL")
			.query(Integer.class)
			.single()).isEqualTo(1);
		jdbc.sql("DELETE FROM dining_table WHERE number = '8'").update();
		assertThat(jdbc.sql("SELECT count(*) FROM dining_table WHERE plan_x IS NOT NULL").query(Long.class).single())
			.isEqualTo(1);
		jdbc.sql("INSERT INTO dining_table (number) VALUES ('8')").update();
		assertThat(jdbc.sql("SELECT plan_x FROM dining_table WHERE number = '8'").query(Integer.class).optional()).isEmpty();
	}

	@Test
	void elementKindIsChecked() {
		jdbc.sql("INSERT INTO floor_plan_element (kind, x, y, w, h, text) VALUES ('BAR', 0, 19, 6, 1, 'Bar')").update();
		assertThatThrownBy(() -> jdbc.sql("INSERT INTO floor_plan_element (kind, x, y, w, h) VALUES ('SOFA', 0, 0, 1, 1)")
			.update()).isInstanceOf(DataIntegrityViolationException.class);
	}

}
