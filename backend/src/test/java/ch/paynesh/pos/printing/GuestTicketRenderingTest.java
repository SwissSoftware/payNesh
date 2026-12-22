package ch.paynesh.pos.printing;

import static org.assertj.core.api.Assertions.assertThat;

import java.nio.charset.Charset;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.EnumSource;

import ch.paynesh.pos.common.Texts;
import ch.paynesh.pos.order.LineStatus;
import ch.paynesh.pos.order.Order;
import ch.paynesh.pos.order.OrderLine;
import ch.paynesh.pos.order.OrderSource;
import ch.paynesh.pos.order.OrderStatus;
import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.support.TestTexts;

/** Spec ticket-printing, "Guest order tickets"; change self-ordering, design D10, task 5.2. */
class GuestTicketRenderingTest {

	private static final Instant SENT = Instant.parse("2026-12-20T18:30:00Z");

	private final TicketRenderer renderer = new TicketRenderer(Clock.fixed(SENT, ZoneOffset.UTC),
			ZoneId.of("Europe/Zurich"), TestTexts.texts());

	private static Order guest(String table, String name) {
		return new Order(42, table, OrderStatus.SENT, null, null, SENT, 1, null, null, null, null, null, null,
				OrderSource.GUEST, name);
	}

	private static Order staff() {
		return new Order(42, "12", OrderStatus.SENT, 1L, "Anna", SENT, 1, null, null, null, null, null, null,
				OrderSource.STAFF, null);
	}

	private static List<OrderLine> lines() {
		return List.of(new OrderLine(1, 42, 1, "Margherita", "Food", 1850, 2, null, LineStatus.SENT, null, null, null,
				81));
	}

	private static List<String> large(Ticket ticket) {
		return ticket.rows().stream().filter(Ticket.Row::large).map(Ticket.Row::text).toList();
	}

	/** Both printer languages print the same rows: ePOS-Print XML and ESC/POS bytes (code page 850). */
	private static void printedInBothFormats(Ticket ticket, String... texts) {
		String epos = EposClient.envelope(ticket);
		String escpos = new String(EscPosEncoder.encode(ticket, ref -> Optional.empty()), Charset.forName("IBM850"));
		for (String text : texts) {
			assertThat(epos).contains(text);
			assertThat(escpos).contains(text);
		}
	}

	/** Scenario "Guest order at a table". */
	@Test
	void guestOrderAtATable() {
		Ticket ticket = renderer.order(guest("12", "Mia"), lines(), null, Printer.PaperWidth.MM80, Language.DE);

		assertThat(large(ticket)).startsWith("** SELFORDER BEZAHLT **", "Mia", "Tisch 12", "Bestellung 42");
		printedInBothFormats(ticket, "SELFORDER BEZAHLT", "Mia", "Tisch 12", "2 x Margherita");
	}

	/** Scenario "Guest order at the counter". */
	@Test
	void guestOrderAtTheCounter() {
		Ticket ticket = renderer.order(guest(null, "Tom"), lines(), null, Printer.PaperWidth.MM80, Language.EN);

		assertThat(large(ticket)).startsWith("*** SELFORDER PAID ***", "Tom", "PICKUP AT COUNTER", "Order 42");
		assertThat(large(ticket)).noneMatch(row -> row.contains("null"));
		printedInBothFormats(ticket, "SELFORDER PAID", "PICKUP AT COUNTER");
	}

	/** Scenario "Staff order unchanged". */
	@Test
	void staffOrderUnchanged() {
		Ticket ticket = renderer.order(staff(), lines(), null, Printer.PaperWidth.MM80, Language.EN);

		assertThat(large(ticket)).startsWith("Table 12", "Order 42", "Anna");
		assertThat(large(ticket)).noneMatch(row -> row.contains("SELFORDER"));
	}

	/** Scenario "Reprint keeps the mark": the stored content is printed again, with the reprint banner on top. */
	@Test
	void reprintKeepsTheMark() {
		Ticket ticket = renderer.order(guest("12", "Mia"), lines(), null, Printer.PaperWidth.MM80, Language.EN);

		Ticket reprint = Ticket.decode(ticket.encode()).asReprint(renderer.reprintBanner(Language.EN));

		assertThat(large(reprint)).contains("*** REPRINT ***", "*** SELFORDER PAID ***", "Mia", "Table 12");
		printedInBothFormats(reprint, "REPRINT", "SELFORDER PAID", "Mia");
	}

	@Test
	void cancellationOfAGuestOrderShowsTheGuestName() {
		Ticket ticket = renderer.storno(guest(null, "Mia"), lines(), "Out of stock", true, null,
				Printer.PaperWidth.MM80, Language.EN);

		assertThat(large(ticket)).contains("PICKUP AT COUNTER", "Order 42 voided", "Mia");
	}

	@Test
	void removedGuestNameLeavesNoEmptyRow() {
		Ticket ticket = renderer.order(guest("12", null), lines(), null, Printer.PaperWidth.MM80, Language.EN);

		assertThat(large(ticket)).startsWith("*** SELFORDER PAID ***", "Table 12");
	}

	/** Scenario "Long guest name on 58 mm paper". */
	@ParameterizedTest
	@EnumSource(Language.class)
	void longGuestNameOn58mmPaper(Language language) {
		String name = "Maximiliane Musterfrau-Beispiel";
		Ticket ticket = renderer.order(guest(null, name), lines(), null, Printer.PaperWidth.MM58, language);

		assertFits58mm(ticket);
		assertThat(String.join("", large(ticket)).replace(" ", "")).contains("MaximilianeMusterfrau-Beispiel");
		printedInBothFormats(ticket, "Maximiliane");
	}

	/** Scenario "Long mark on 58 mm paper": the paid mark and counter pickup wrap instead of being cut. */
	@ParameterizedTest
	@EnumSource(Language.class)
	void longMarkOn58mmPaper(Language language) {
		Ticket ticket = renderer.order(guest(null, "Mia"), lines(), null, Printer.PaperWidth.MM58, language);
		Ticket numbered = ticket.numbered("Bar", 7, Printer.PaperWidth.MM58);

		assertFits58mm(numbered);
		String all = String.join(" ", large(ticket));
		assertThat(all).contains("SELFORDER");
		String pickup = TestTexts.texts().get(language, "ticket.counterPickup");
		for (String word : pickup.split(" ")) {
			assertThat(all).contains(word);
		}
	}

	private static void assertFits58mm(Ticket ticket) {
		assertThat(ticket.rows()).allSatisfy(
				row -> assertThat(row.text().length()).as(row.text()).isLessThanOrEqualTo(row.large() ? 16 : 32));
	}

}
