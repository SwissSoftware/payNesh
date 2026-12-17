package ch.paynesh.pos.printing;

import java.util.ArrayList;
import java.util.List;

/**
 * A rendered ticket: rows of text, each printed large (double width and height) or normal, and image rows that print
 * the company logo. Stored in {@code print_job.content} as one row per line, large rows prefixed with "# ", normal
 * rows with two spaces, image rows as "@ " plus the logo reference (change add-business-logo, design D6), and the rows
 * of the ticket number label as "N " (change fit-prints-to-58mm-paper, design D2), so a reprint prints exactly the same
 * and the stored text is readable.
 */
public record Ticket(List<Row> rows) {

	/**
	 * A text row, or an image row when {@code imageRef} is set (then {@code text} is empty). {@code label} marks a large
	 * row of the ticket number label, so a relabel finds all of them (change fit-prints-to-58mm-paper, design D2).
	 */
	public record Row(boolean large, String text, String imageRef, boolean label) {

		public Row(boolean large, String text, String imageRef) {
			this(large, text, imageRef, false);
		}

		public Row(boolean large, String text) {
			this(large, text, null);
		}

		/** A row that prints the logo with this reference. */
		public static Row image(String imageRef) {
			return new Row(false, "", imageRef);
		}

		/** A large row of the ticket number label. */
		public static Row label(String text) {
			return new Row(true, text, null, true);
		}

		public boolean isImage() {
			return imageRef != null;
		}

	}

	private static final String IMAGE_PREFIX = "@ ";

	private static final String LABEL_PREFIX = "N ";

	public static Ticket decode(String content) {
		List<Row> rows = new ArrayList<>();
		for (String line : content.split("\n", -1)) {
			if (line.startsWith(IMAGE_PREFIX)) {
				rows.add(Row.image(line.substring(IMAGE_PREFIX.length())));
			}
			else if (line.startsWith(LABEL_PREFIX)) {
				rows.add(Row.label(line.substring(LABEL_PREFIX.length())));
			}
			else {
				rows.add(new Row(line.startsWith("# "), line.length() >= 2 ? line.substring(2) : ""));
			}
		}
		return new Ticket(rows);
	}

	public String encode() {
		var sb = new StringBuilder();
		for (Row row : rows) {
			if (!sb.isEmpty()) {
				sb.append('\n');
			}
			if (row.isImage()) {
				sb.append(IMAGE_PREFIX).append(row.imageRef());
			}
			else {
				sb.append(row.label() ? LABEL_PREFIX : row.large() ? "# " : "  ").append(row.text());
			}
		}
		return sb.toString();
	}

	/**
	 * The same ticket with a REPRINT {@code banner} on top, so it is not mistaken for a new order. The stored rows stay
	 * unchanged, so they keep the language they were created in (spec localization, "Reprint after a language change").
	 */
	public Ticket asReprint(String banner) {
		List<Row> marked = new ArrayList<>();
		marked.add(new Row(true, banner));
		marked.addAll(rows);
		return new Ticket(marked);
	}

	/**
	 * The ticket with its running number on top, e.g. "BAR 0142" (design D3). When the label does not fit on one large
	 * row of {@code paper}, the name is wrapped onto its own rows and the number gets a row of its own (change
	 * fit-prints-to-58mm-paper, design D1).
	 */
	public Ticket numbered(String printerName, int ticketNo, Printer.PaperWidth paper) {
		List<Row> numbered = new ArrayList<>(labelRows(printerName, ticketNo, paper));
		numbered.addAll(rows);
		return new Ticket(numbered);
	}

	/**
	 * The ticket with its number label replaced, for a ticket moved to another printer (redirect-open-tickets, D4). All
	 * label rows are replaced; a ticket stored before label rows were marked has its label in row 0 (change
	 * fit-prints-to-58mm-paper, design D2).
	 */
	public Ticket relabeled(String printerName, int ticketNo, Printer.PaperWidth paper) {
		List<Row> relabeled = new ArrayList<>(rows);
		int at = 0;
		for (int i = 0; i < relabeled.size(); i++) {
			if (relabeled.get(i).label()) {
				at = i;
				break;
			}
		}
		if (!relabeled.removeIf(Row::label)) {
			relabeled.remove(0);
		}
		relabeled.addAll(at, labelRows(printerName, ticketNo, paper));
		return new Ticket(relabeled);
	}

	private static List<Row> labelRows(String printerName, int ticketNo, Printer.PaperWidth paper) {
		int width = paper.columns() / 2;
		String label = label(printerName, ticketNo);
		if (label.length() <= width) {
			return List.of(Row.label(label));
		}
		List<Row> rows = new ArrayList<>();
		wrap(printerName.toUpperCase(), width).forEach(text -> rows.add(Row.label(text)));
		rows.add(Row.label(String.format("%04d", ticketNo)));
		return rows;
	}

	/** The label on one line, e.g. "BAR 0142", as shown in the app. */
	public static String label(String printerName, int ticketNo) {
		return printerName.toUpperCase() + " " + String.format("%04d", ticketNo);
	}

	/**
	 * A mark such as "*** STORNO ***" that fits in {@code width} characters: with fewer stars, or none, when the word
	 * is long (change add-multilanguage-support).
	 */
	public static String banner(String mark, int width) {
		for (String stars : new String[] { "***", "**", "*" }) {
			String banner = stars + " " + mark + " " + stars;
			if (banner.length() <= width) {
				return banner;
			}
		}
		return mark;
	}

	/** Splits {@code text} into rows of at most {@code width} characters, at spaces where possible. */
	public static List<String> wrap(String text, int width) {
		List<String> rows = new ArrayList<>();
		String rest = text;
		while (rest.length() > width) {
			int cut = rest.lastIndexOf(' ', width);
			if (cut <= 0) {
				rows.add(rest.substring(0, width));
				rest = rest.substring(width);
			}
			else {
				rows.add(rest.substring(0, cut));
				rest = rest.substring(cut + 1);
			}
		}
		rows.add(rest);
		return rows;
	}

	/** A ticket for 80 mm paper. */
	public static Builder builder() {
		return new Builder(Printer.PaperWidth.MM80);
	}

	/** A ticket whose separators fit {@code paper} (change add-escpos-printers, design D2). */
	public static Builder builder(Printer.PaperWidth paper) {
		return new Builder(paper);
	}

	public static final class Builder {

		private final List<Row> rows = new ArrayList<>();

		private final int columns;

		private Builder(Printer.PaperWidth paper) {
			this.columns = paper.columns();
		}

		/** Characters per row at normal size. */
		public int columns() {
			return columns;
		}

		public Builder large(String text) {
			rows.add(new Row(true, text));
			return this;
		}

		public Builder normal(String text) {
			rows.add(new Row(false, text));
			return this;
		}

		/** A logo row (design D6). */
		public Builder image(String imageRef) {
			rows.add(Row.image(imageRef));
			return this;
		}

		public Builder separator() {
			return normal("-".repeat(columns));
		}

		public Ticket build() {
			return new Ticket(List.copyOf(rows));
		}

	}

}
