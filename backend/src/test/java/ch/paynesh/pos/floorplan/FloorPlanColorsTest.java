package ch.paynesh.pos.floorplan;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

/** Change export-floor-plan-pdf, design D4, task 1.2. */
class FloorPlanColorsTest {

	@Test
	void groupColorsMatchTheApp() {
		// itemFillColors in app/lib/menu/menu_browser.dart
		assertThat(FloorPlanColors.GROUPS).containsExactly(0xFFE0B2, 0xBBDEFB, 0xE1BEE7, 0xC8E6C9, 0xFFCDD2, 0xB2EBF2,
				0xD7CCC8, 0xF8BBD0, 0xFFECB3, 0xC5CAE9);
	}

	@Test
	void groupColorIsStableByIdAndNeutralWithoutGroup() {
		assertThat(FloorPlanColors.groupColor(3L)).isEqualTo(0xC8E6C9);
		assertThat(FloorPlanColors.groupColor(13L)).isEqualTo(0xC8E6C9);
		assertThat(FloorPlanColors.groupColor(10L)).isEqualTo(0xFFE0B2);
		assertThat(FloorPlanColors.groupColor(null)).isEqualTo(FloorPlanColors.NEUTRAL);
	}

	@Test
	void zonesArePremixed() {
		assertThat(FloorPlanColors.zoneFill(0x000000)).isEqualTo(0x8C8C8C);
		assertThat(FloorPlanColors.zoneBorder(0xFFFFFF)).isEqualTo(0xA6A6A6);
		assertThat(FloorPlanColors.zoneFill(0xFFFFFF)).isEqualTo(0xFFFFFF);
	}

}
