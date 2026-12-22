package ch.paynesh.pos.floorplan;

import java.util.List;

/**
 * The venue's floor plan (change add-floor-plan): a grid of {@code width × height} cells with the placed tables, the
 * group zones, and the decoration. All positions and sizes are grid cells.
 */
public record FloorPlan(int width, int height, List<Table> tables, List<Zone> zones, List<Element> elements) {

	public enum Shape {
		ROUND, RECT
	}

	public enum Kind {
		WALL, BAR, ENTRANCE, LABEL
	}

	/** A placed table; {@code groupId} is null for ungrouped tables. */
	public record Table(long id, String number, String name, Long groupId, boolean active, int x, int y, int w, int h,
			Shape shape) {
	}

	/** The zone of a table group, labeled with the group name. */
	public record Zone(long groupId, String name, int x, int y, int w, int h) {
	}

	/** Decoration; {@code text} is optional except for labels. */
	public record Element(long id, Kind kind, int x, int y, int w, int h, String text) {
	}

	/** Whether nothing is placed yet. */
	public boolean isEmpty() {
		return tables.isEmpty() && zones.isEmpty() && elements.isEmpty();
	}

}
