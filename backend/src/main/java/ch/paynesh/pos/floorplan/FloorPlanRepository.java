package ch.paynesh.pos.floorplan;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** Plan size, placements stored on {@code dining_table} and {@code table_group}, and decoration (design D1). */
@Repository
public class FloorPlanRepository {

	private final JdbcClient jdbc;

	public FloorPlanRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	/** Width and height of the one plan. */
	public int[] size() {
		return jdbc.sql("SELECT width, height FROM floor_plan WHERE id = 1")
			.query((rs, row) -> new int[] { rs.getInt("width"), rs.getInt("height") })
			.single();
	}

	/** Placed tables, active ones only unless {@code withInactive}. */
	public List<FloorPlan.Table> placedTables(boolean withInactive) {
		return jdbc.sql("""
				SELECT id, number, name, group_id, active, plan_x, plan_y, plan_w, plan_h, plan_shape
				FROM dining_table WHERE plan_x IS NOT NULL""" + (withInactive ? "" : " AND active") + " ORDER BY id")
			.query(this::mapTable)
			.list();
	}

	public List<FloorPlan.Zone> zones() {
		return jdbc.sql("""
				SELECT id, name, plan_x, plan_y, plan_w, plan_h FROM table_group WHERE plan_x IS NOT NULL
				ORDER BY display_order, lower(name)""")
			.query((rs, row) -> new FloorPlan.Zone(rs.getLong("id"), rs.getString("name"), rs.getInt("plan_x"),
					rs.getInt("plan_y"), rs.getInt("plan_w"), rs.getInt("plan_h")))
			.list();
	}

	public List<FloorPlan.Element> elements() {
		return jdbc.sql("SELECT id, kind, x, y, w, h, text FROM floor_plan_element ORDER BY id")
			.query((rs, row) -> new FloorPlan.Element(rs.getLong("id"), FloorPlan.Kind.valueOf(rs.getString("kind")),
					rs.getInt("x"), rs.getInt("y"), rs.getInt("w"), rs.getInt("h"), rs.getString("text")))
			.list();
	}

	public void setSize(int width, int height) {
		jdbc.sql("UPDATE floor_plan SET width = ?, height = ? WHERE id = 1").params(width, height).update();
	}

	public void clearPlacements() {
		jdbc.sql("""
				UPDATE dining_table SET plan_x = NULL, plan_y = NULL, plan_w = NULL, plan_h = NULL, plan_shape = NULL
				WHERE plan_x IS NOT NULL""").update();
		jdbc.sql("""
				UPDATE table_group SET plan_x = NULL, plan_y = NULL, plan_w = NULL, plan_h = NULL
				WHERE plan_x IS NOT NULL""").update();
		jdbc.sql("DELETE FROM floor_plan_element").update();
	}

	public void placeTable(long id, int x, int y, int w, int h, FloorPlan.Shape shape) {
		jdbc.sql("UPDATE dining_table SET plan_x = ?, plan_y = ?, plan_w = ?, plan_h = ?, plan_shape = ? WHERE id = ?")
			.params(x, y, w, h, shape.name(), id)
			.update();
	}

	public void placeZone(long groupId, int x, int y, int w, int h) {
		jdbc.sql("UPDATE table_group SET plan_x = ?, plan_y = ?, plan_w = ?, plan_h = ? WHERE id = ?")
			.params(x, y, w, h, groupId)
			.update();
	}

	public void insertElement(FloorPlan.Kind kind, int x, int y, int w, int h, String text) {
		jdbc.sql("INSERT INTO floor_plan_element (kind, x, y, w, h, text) VALUES (?, ?, ?, ?, ?, ?)")
			.params(kind.name(), x, y, w, h, text)
			.update();
	}

	private FloorPlan.Table mapTable(ResultSet rs, int row) throws SQLException {
		return new FloorPlan.Table(rs.getLong("id"), rs.getString("number"), rs.getString("name"),
				rs.getObject("group_id", Long.class), rs.getBoolean("active"), rs.getInt("plan_x"), rs.getInt("plan_y"),
				rs.getInt("plan_w"), rs.getInt("plan_h"), FloorPlan.Shape.valueOf(rs.getString("plan_shape")));
	}

}
