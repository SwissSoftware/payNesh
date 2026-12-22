package ch.paynesh.pos.floorplan;

import org.openpdf.text.PageSize;
import org.openpdf.text.Rectangle;

/**
 * The paper sizes of the floor plan PDF (change export-floor-plan-pdf, design D2); the PDF turns the page to landscape
 * for wide plans (design D7).
 */
public enum Paper {

	A4(PageSize.A4), A3(PageSize.A3), A2(PageSize.A2);

	private final Rectangle size;

	Paper(Rectangle size) {
		this.size = size;
	}

	/** The portrait page size in points. */
	public Rectangle size() {
		return size;
	}

}
