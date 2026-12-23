package ch.paynesh.pos.floorplan;

import java.util.List;

/**
 * The colors of the floor plan PDF (change export-floor-plan-pdf, design D4), as {@code 0xRRGGBB}. They mirror the app's
 * light theme so the printed plan looks like the plan on screen. Zone fills are premixed with white instead of being
 * transparent, so they print the same on every printer.
 */
final class FloorPlanColors {

	/**
	 * The group colors, a copy of {@code itemFillColors} in {@code app/lib/menu/menu_browser.dart}. Keep both lists in
	 * sync.
	 */
	static final List<Integer> GROUPS = List.of(0xFFE0B2, 0xBBDEFB, 0xE1BEE7, 0xC8E6C9, 0xFFCDD2, 0xB2EBF2, 0xD7CCC8,
			0xF8BBD0, 0xFFECB3, 0xC5CAE9);

	/** Ungrouped tables: the app's light-theme {@code surfaceContainerHighest}. */
	static final int NEUTRAL = 0xDFE3E7;

	/** Text on tables, zones, and the bar counter: the app's {@code itemTextColor} (black87) on white. */
	static final int TEXT = 0x212121;

	/** Labels and the outline of the plan area: the app's {@code onSurface} and {@code outlineVariant}. */
	static final int LABEL = 0x181C1F;

	static final int OUTLINE = 0xC0C7CD;

	static final int WALL = 0x455A64;

	static final int BAR = 0xBCAAA4;

	static final int BAR_BORDER = 0x6D4C41;

	/** The entrance: the app's light-theme primary (brand blue). */
	static final int ENTRANCE = 0x1C6585;

	static final int WHITE = 0xFFFFFF;

	private FloorPlanColors() {
	}

	/** The color of a table group, stable by id; {@code null} (no group) gives {@link #NEUTRAL}. */
	static int groupColor(Long groupId) {
		return groupId == null ? NEUTRAL : GROUPS.get(Math.floorMod(groupId, GROUPS.size()));
	}

	/** A zone's fill: 45 % of the group color on white, like the app's translucent zone. */
	static int zoneFill(int color) {
		return mix(WHITE, color, 0.45);
	}

	/** A zone's border: the group color 35 % toward black. */
	static int zoneBorder(int color) {
		return mix(color, 0x000000, 0.35);
	}

	/** {@code from} moved {@code t} (0..1) toward {@code to}, per channel. */
	static int mix(int from, int to, double t) {
		int r = channel(from >> 16, to >> 16, t);
		int g = channel(from >> 8, to >> 8, t);
		int b = channel(from, to, t);
		return (r << 16) | (g << 8) | b;
	}

	private static int channel(int from, int to, double t) {
		int a = from & 0xFF;
		int b = to & 0xFF;
		return (int) Math.round(a + (b - a) * t);
	}

	static int red(int rgb) {
		return (rgb >> 16) & 0xFF;
	}

	static int green(int rgb) {
		return (rgb >> 8) & 0xFF;
	}

	static int blue(int rgb) {
		return rgb & 0xFF;
	}

}
