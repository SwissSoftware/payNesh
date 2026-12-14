package ch.paynesh.pos.printing;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.EnumSource;
import org.springframework.beans.factory.annotation.Autowired;

import ch.paynesh.pos.settings.Language;

/**
 * Production, cancellation, and test tickets in the business language (spec localization, "Documents in the business
 * language" and "Document marks and file names"; change add-multilanguage-support, task 4.1).
 */
class TicketLanguageTest extends PrintingTestSupport {

	@Autowired
	TicketRenderer renderer;

	private String waiter;

	private String admin;

	private long cola;

	@BeforeEach
	void setUp() throws Exception {
		waiter = waiterToken();
		admin = adminToken();
		printer("Bar", OFFLINE, Station.BAR);
		cola = item("Drinks", "Cola", Station.BAR);
		clock.set("2026-10-29T18:30:00Z");
	}

	@ParameterizedTest
	@CsvSource({ "EN, *** VOID ***, Table 12, Reason: spilled", "DE, *** STORNO ***, Tisch 12, Grund: spilled",
			"FR, *** ANNULATION ***, Table 12, Motif: spilled", "IT, *** STORNO ***, Tavolo 12, Motivo: spilled",
			"ES, *** ANULACIÓN ***, Mesa 12, Motivo: spilled" })
	void cancellationTicketIsMarkedInTheBusinessLanguage(Language language, String mark, String table, String reason)
			throws Exception {
		setLanguage(language);
		long id = sendOrder(waiter, "12", line(cola, 2));

		postJson(admin, "/admin/orders/" + id + "/lines/" + lineId(id, "Cola") + "/cancel", json("reason", "spilled"))
			.andExpect(status().isOk());

		assertThat(jobs(id).getFirst().content()).contains("# " + table + "\n");
		assertThat(jobs(id).getLast().content()).contains("# " + mark + "\n", "# " + table + "\n", "# " + reason);
	}

	@Test
	void italianProductionTicketHasItalianLabels() throws Exception {
		setLanguage(Language.IT);
		long id = sendOrder(waiter, "12", line(cola, 1));

		assertThat(jobs(id).getFirst().content()).contains("# Tavolo 12\n", "# Ordine " + id + "\n", "# 1 x Cola");
	}

	/** Spec localization, "Reprint after a language change": the stored rows stay as they were created. */
	@Test
	void reprintAfterALanguageChangeKeepsTheStoredRows() throws Exception {
		setLanguage(Language.DE);
		long id = sendOrder(waiter, "12", line(cola, 1));
		PrintJob original = jobs(id).getFirst();
		jdbc.sql("UPDATE print_job SET status = 'printed' WHERE id = ?").param(original.id()).update();
		setLanguage(Language.EN);

		as(waiter, post("/orders/" + id + "/tickets/" + original.id() + "/reprint")).andExpect(status().isCreated());

		String reprinted = jobs(id).getLast().content();
		assertThat(reprinted).startsWith("# *** REPRINT ***\n").contains("# Tisch 12\n").doesNotContain("Table 12");
		assertThat(Ticket.decode(reprinted).rows().subList(1, Ticket.decode(reprinted).rows().size()))
			.isEqualTo(Ticket.decode(original.content()).rows());
	}

	/** Task 4.1: in every language no row of a production, cancellation, or test ticket is wider than 58 mm paper. */
	@ParameterizedTest
	@EnumSource(Language.class)
	void noRowIsWiderThan58mmPaperInAnyLanguage(Language language) throws Exception {
		setLanguage(language);
		long pass = printerRepository.insert(new PrinterRepository.Fields("Pass", "127.0.0.1", "local_printer", true,
				true, true, Printer.Connection.ESCPOS, 9100, Printer.PaperWidth.MM58, null));
		assign(pass, "Drinks");
		long id = sendOrder(waiter, "12", line(cola, 2));
		postJson(admin, "/admin/orders/" + id + "/lines/" + lineId(id, "Cola") + "/cancel", json("reason", "spilled"))
			.andExpect(status().isOk());
		long other = sendOrder(waiter, "123456", line(cola, 1));
		postJson(admin, "/admin/orders/" + other + "/void", json("reason", "guests left")).andExpect(status().isOk());

		List<Ticket> tickets = new java.util.ArrayList<>();
		for (PrintJob job : jobRepository.findByOrder(id)) {
			if (job.printerName().equals("Pass")) {
				tickets.add(Ticket.decode(job.content()));
			}
		}
		for (PrintJob job : jobRepository.findByOrder(other)) {
			if (job.printerName().equals("Pass")) {
				tickets.add(Ticket.decode(job.content()));
			}
		}
		Printer printer = printerRepository.findById(pass).orElseThrow();
		tickets.add(renderer.testTicket(printer, List.of(), null, language));

		assertThat(tickets).hasSizeGreaterThanOrEqualTo(4);
		for (Ticket ticket : tickets) {
			for (Ticket.Row row : ticket.rows()) {
				if (!row.isImage()) {
					assertThat(row.text().length()).as(language + ": " + row.text())
						.isLessThanOrEqualTo(row.large() ? 16 : 32);
				}
			}
		}
	}

}
