package ch.paynesh.pos.printing;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.List;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.common.Texts;
import ch.paynesh.pos.order.Order;
import ch.paynesh.pos.order.OrderLine;
import ch.paynesh.pos.settings.Language;

/**
 * Production ticket layout (spec ticket-printing, "Ticket content" and "Cancellation tickets"). Callers pass the
 * lines routed to one printer. Prices are left out on purpose. Labels are in the {@code language} the caller passes,
 * the business language when the ticket is created; the stored ticket keeps it (spec localization, "Documents in the
 * business language"). Large label rows are wrapped to half the paper's columns, so no row is wider than the paper.
 */
@Component
public class TicketRenderer {

	private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("dd.MM.yyyy HH:mm");

	/** Characters of the narrowest large row (58 mm paper), used for marks whose paper is not known. */
	static final int NARROWEST_LARGE = Printer.PaperWidth.MM58.columns() / 2;

	private final Clock clock;

	private final ZoneId zone;

	private final Texts texts;

	public TicketRenderer(Clock clock, @Value("${pos.time-zone}") ZoneId zone, Texts texts) {
		this.clock = clock;
		this.zone = zone;
		this.texts = texts;
	}

	/**
	 * The ticket for the lines of a sent order that go to one printer. {@code logoRef} is the logo to print first, or
	 * null; once numbered, it sits directly below the ticket number (change add-business-logo, design D6). Separators
	 * fit the printer's {@code paper} (change add-escpos-printers, design D2).
	 */
	public Ticket order(Order order, List<OrderLine> lines, String logoRef, Printer.PaperWidth paper,
			Language language) {
		var t = new Labels(logo(Ticket.builder(paper), logoRef));
		if (order.guest()) {
			// Change self-ordering, design D10: paid mark, guest name, then table or counter pickup.
			t.large(Ticket.banner(texts.get(language, "ticket.selfOrderPaid"), paper.columns() / 2));
			guestName(t, order);
			t.large(place(order, language));
			t.large(texts.get(language, "ticket.order", String.valueOf(order.id())));
			t.large(format(order.sentAt()));
		}
		else {
			t.large(texts.get(language, "ticket.table", order.tableLabel()));
			t.large(texts.get(language, "ticket.order", String.valueOf(order.id())));
			t.large(order.sentByName());
			t.large(format(order.sentAt()));
		}
		t.separator();
		lines(t, lines);
		return t.build();
	}

	/**
	 * A cancellation ticket for one printer: a single cancelled line, or all of the printer's lines that a void
	 * cancelled. {@code logoRef} as for {@link #order}.
	 */
	public Ticket storno(Order order, List<OrderLine> lines, String reason, boolean orderVoided, String logoRef,
			Printer.PaperWidth paper, Language language) {
		var t = new Labels(logo(Ticket.builder(paper), logoRef));
		t.builder().large(Ticket.banner(texts.get(language, "ticket.cancelMark"), paper.columns() / 2));
		t.large(order.guest() ? place(order, language) : texts.get(language, "ticket.table", order.tableLabel()));
		t.large(texts.get(language, orderVoided ? "ticket.orderVoided" : "ticket.order", String.valueOf(order.id())));
		if (order.guest()) {
			guestName(t, order);
		}
		t.large(format(clock.instant()));
		t.separator();
		lines(t, lines);
		t.separator();
		t.large(texts.get(language, "ticket.reason", reason));
		return t.build();
	}

	/**
	 * Says what the printer prints: the categories of its tickets and/or receipts (design D8). {@code logoRef} is
	 * printed first so admins can check the logo quality, or null.
	 */
	public Ticket testTicket(Printer printer, List<PrinterRepository.CategoryRef> categories, String logoRef,
			Language language) {
		var t = new Labels(logo(Ticket.builder(printer.paperWidth()), logoRef));
		t.large(texts.get(language, "ticket.testPrint"));
		t.large(printer.name());
		t.large(format(clock.instant()));
		t.separator();
		if (printer.printsTickets()) {
			t.normal(texts.get(language, "ticket.printsTickets", categories.isEmpty()
					? texts.get(language, "ticket.noCategories")
					: String.join(", ", categories.stream().map(PrinterRepository.CategoryRef::name).toList())));
		}
		if (printer.printsReceipts()) {
			t.normal(texts.get(language, "ticket.printsReceipts"));
		}
		if (!printer.printsTickets() && !printer.printsReceipts()) {
			t.normal(texts.get(language, "ticket.printsNothing"));
		}
		t.normal(texts.get(language, "ticket.specialCharacters", "ä ö ü Ä Ö Ü é è à ç ñ"));
		return t.build();
	}

	/** The table of a guest order, or the counter pickup mark without tables (change self-ordering, D10). */
	private String place(Order order, Language language) {
		return order.tableLabel() == null ? texts.get(language, "ticket.counterPickup")
				: texts.get(language, "ticket.table", order.tableLabel());
	}

	/** The guest name in double height; missing once removed after 90 days (spec self-ordering). */
	private static void guestName(Labels t, Order order) {
		if (order.guestName() != null) {
			t.large(order.guestName());
		}
	}

	/** The banner a reprinted ticket gets on top, e.g. "*** REPRINT ***", in {@code language}. */
	public String reprintBanner(Language language) {
		return Ticket.banner(texts.get(language, "ticket.reprintMark"), NARROWEST_LARGE);
	}

	private static Ticket.Builder logo(Ticket.Builder t, String logoRef) {
		return logoRef == null ? t : t.image(logoRef);
	}

	/** Item lines and notes, wrapped like the label rows (change fit-prints-to-58mm-paper, design D6). */
	private static void lines(Labels t, List<OrderLine> lines) {
		for (OrderLine line : lines) {
			t.large(line.qty() + " x " + line.name());
			if (line.note() != null) {
				t.large("  > " + line.note());
			}
		}
	}

	private String format(Instant instant) {
		return TIME.format(instant.atZone(zone));
	}

	/** Adds label rows wrapped to the paper: large rows to half its columns, normal rows to its columns. */
	private record Labels(Ticket.Builder builder) {

		void large(String text) {
			Ticket.wrap(text, builder.columns() / 2).forEach(builder::large);
		}

		void normal(String text) {
			Ticket.wrap(text, builder.columns()).forEach(builder::normal);
		}

		void separator() {
			builder.separator();
		}

		Ticket build() {
			return builder.build();
		}

	}

}
