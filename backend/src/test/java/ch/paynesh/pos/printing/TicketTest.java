package ch.paynesh.pos.printing;

import static ch.paynesh.pos.printing.Printer.PaperWidth.MM58;
import static ch.paynesh.pos.printing.Printer.PaperWidth.MM80;
import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;

import org.junit.jupiter.api.Test;

/** Storage format of tickets, including the logo row (change add-business-logo, design D6). */
class TicketTest {

	private static final String LOGO = "0123456789abcdef0123456789abcdef.png";

	@Test
	void imageRowsRoundTrip() {
		var ticket = new Ticket(List.of(new Ticket.Row(true, "Table 1"), Ticket.Row.image(LOGO),
				new Ticket.Row(false, "@ not an image"), new Ticket.Row(false, "")));
		String content = ticket.encode();
		assertThat(content).isEqualTo("# Table 1\n@ " + LOGO + "\n  @ not an image\n  ");
		assertThat(Ticket.decode(content)).isEqualTo(ticket);
		assertThat(Ticket.decode(content).rows().get(1).isImage()).isTrue();
		assertThat(Ticket.decode(content).rows().get(2).isImage()).isFalse();
	}

	@Test
	void oldContentDecodesUnchanged() {
		String old = "# KITCHEN 0001\n# Table 12\n  " + "-".repeat(48) + "\n# 1 x Margherita\n  \n  Vielen Dank!";
		Ticket ticket = Ticket.decode(old);
		assertThat(ticket.rows()).noneMatch(Ticket.Row::isImage);
		assertThat(ticket.rows()).extracting(Ticket.Row::text)
			.containsExactly("KITCHEN 0001", "Table 12", "-".repeat(48), "1 x Margherita", "", "Vielen Dank!");
		assertThat(ticket.encode()).isEqualTo(old);
	}

	@Test
	void numberedReprintAndRelabelKeepTheLogoBelowTheNumber() {
		Ticket content = Ticket.builder().image(LOGO).large("Table 1").build();
		Ticket numbered = content.numbered("Bar", 142, MM80);
		assertThat(numbered.encode()).isEqualTo("N BAR 0142\n@ " + LOGO + "\n# Table 1");
		assertThat(numbered.relabeled("Kitchen", 7, MM80).encode())
			.isEqualTo("N KITCHEN 0007\n@ " + LOGO + "\n# Table 1");
		assertThat(Ticket.decode(numbered.encode()).asReprint("*** REPRINT ***").encode())
			.isEqualTo("# *** REPRINT ***\nN BAR 0142\n@ " + LOGO + "\n# Table 1");
	}

	// --- label on narrow paper (change fit-prints-to-58mm-paper)

	private static final Ticket CONTENT = Ticket.builder(MM58).large("Table 1").normal("1 x Beer").build();

	@Test
	void labelRowsRoundTripAsLargeRows() {
		Ticket numbered = CONTENT.numbered("Kasse Terrasse", 142, MM58);
		String content = numbered.encode();
		assertThat(content).isEqualTo("N KASSE TERRASSE\nN 0142\n# Table 1\n  1 x Beer");
		Ticket decoded = Ticket.decode(content);
		assertThat(decoded).isEqualTo(numbered);
		assertThat(decoded.rows().get(0).large()).isTrue();
		assertThat(decoded.rows().get(0).label()).isTrue();
		assertThat(decoded.rows().get(2).label()).isFalse();
		assertThat(decoded.encode()).isEqualTo(content);
		assertThat(Ticket.decode("# KITCHEN 0001\n  x").rows()).noneMatch(Ticket.Row::label);
	}

	/** Scenario "Short label stays on one row". */
	@Test
	void shortLabelStaysOnOneRow() {
		assertThat(CONTENT.numbered("Bar", 142, MM58).encode()).startsWith("N BAR 0142\n# Table 1");
	}

	/** Scenario "Long printer name on 58 mm paper". */
	@Test
	void longPrinterNameOn58mmPaperGetsItsOwnRows() {
		assertThat(CONTENT.numbered("Kasse Terrasse", 142, MM58).rows()).extracting(Ticket.Row::text)
			.startsWith("KASSE TERRASSE", "0142", "Table 1");
		assertThat(CONTENT.numbered("Kasse Theke Erdgeschoss Nord", 142, MM58).rows()).extracting(Ticket.Row::text)
			.startsWith("KASSE THEKE", "ERDGESCHOSS NORD", "0142", "Table 1")
			.allSatisfy(text -> assertThat(text.length()).isLessThanOrEqualTo(16));
	}

	/** Scenario "Long printer name on 80 mm paper". */
	@Test
	void longPrinterNameOn80mmPaperStaysOnOneRow() {
		assertThat(CONTENT.numbered("Kasse Terrasse", 142, MM80).encode()).startsWith("N KASSE TERRASSE 0142\n# Table 1");
	}

	/** Scenario "Moved ticket gets a new split label". */
	@Test
	void movedTicketReplacesAllLabelRows() {
		Ticket numbered = Ticket.decode(CONTENT.numbered("Kasse Terrasse", 142, MM58).encode());
		assertThat(numbered.relabeled("Bar", 9, MM58).encode()).isEqualTo("N BAR 0009\n# Table 1\n  1 x Beer");
	}

	/** Scenario "Ticket stored before the change is moved". */
	@Test
	void ticketStoredBeforeTheChangeReplacesRowZero() {
		Ticket old = Ticket.decode("# KITCHEN 0007\n# Table 1\n  1 x Beer");
		assertThat(old.relabeled("Kasse Terrasse", 3, MM58).encode())
			.isEqualTo("N KASSE TERRASSE\nN 0003\n# Table 1\n  1 x Beer");
	}

	@Test
	void reprintKeepsTheSplitLabelBelowTheBanner() {
		Ticket numbered = Ticket.decode(CONTENT.numbered("Kasse Terrasse", 142, MM58).encode());
		assertThat(numbered.asReprint("*** NACHDRUCK ***").encode())
			.isEqualTo("# *** NACHDRUCK ***\nN KASSE TERRASSE\nN 0142\n# Table 1\n  1 x Beer");
	}

}
