package ch.paynesh.pos.floorplan;

import java.util.List;

/**
 * The whole plan as the admin saves it (design D2). Tables and groups not listed are not placed afterwards. All
 * values are checked by {@link FloorPlanService}; numbers are boxed so that missing ones become field errors.
 */
public record FloorPlanUpdate(Integer width, Integer height, List<TablePlacement> tables, List<ZonePlacement> zones,
		List<ElementPlacement> elements) {

	/** {@code shape} is {@code ROUND} or {@code RECT}. */
	public record TablePlacement(Long id, Integer x, Integer y, Integer w, Integer h, String shape) {
	}

	public record ZonePlacement(Long groupId, Integer x, Integer y, Integer w, Integer h) {
	}

	/** {@code kind} is {@code WALL}, {@code BAR}, {@code ENTRANCE}, or {@code LABEL}; labels need a text. */
	public record ElementPlacement(String kind, Integer x, Integer y, Integer w, Integer h, String text) {
	}

}
