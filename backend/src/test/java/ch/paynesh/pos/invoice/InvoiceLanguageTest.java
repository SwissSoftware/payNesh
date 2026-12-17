package ch.paynesh.pos.invoice;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.List;

import org.junit.jupiter.api.Test;
import org.openpdf.text.pdf.PdfReader;
import org.openpdf.text.pdf.parser.PdfTextExtractor;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpHeaders;

import ch.paynesh.pos.printing.PrintJob;
import ch.paynesh.pos.printing.PrintJobRepository;
import ch.paynesh.pos.printing.PrinterRepository;
import ch.paynesh.pos.settings.Language;

/**
 * Invoices keep the language they were issued in (spec invoicing, "Invoice content" and "A4 invoice as PDF"; spec
 * ticket-printing, "Receipt content"; change add-multilanguage-support, design D2).
 */
class InvoiceLanguageTest extends InvoiceTestSupport {

	@Autowired
	PrinterRepository printers;

	@Autowired
	PrintJobRepository jobs;

	@Test
	void invoiceKeepsTheLanguageItWasIssuedIn() throws Exception {
		setLanguage(Language.IT);
		long invoice = issued(confirm(laura, line(facial, 1)));
		setLanguage(Language.EN);

		assertThat(jdbc.sql("SELECT language FROM invoice WHERE id = ?").param(invoice).query(String.class).single())
			.isEqualTo("it");
		assertThat(pdfText(invoice, "Fattura-2026-0001.pdf")).contains("Fattura 2026-0001", "Totale CHF");
	}

	@Test
	void frenchInvoiceHasFrenchPdfAndReceipt() throws Exception {
		printers.insert("Counter", "192.0.2.1", "local_printer", false, true, true);
		setLanguage(Language.FR);
		long invoice = issued(confirm(laura, line(facial, 1)));

		assertThat(pdfText(invoice, "Facture-2026-0001.pdf")).contains("Facture 2026-0001", "Quantité",
				"Désignation", "Merci de votre visite.");
		assertThat(receipts(invoice)).singleElement()
			.satisfies(r -> assertThat(r.content()).contains("# Facture n° 2026-0001", "  Date ", "Merci beaucoup!"));
	}

	@Test
	void downloadPdfOfAnItalianInvoice() throws Exception {
		setLanguage(Language.IT);
		long invoice = issued(confirm(laura, line(facial, 1)));

		pdfText(invoice, "Fattura-2026-0001.pdf");
	}

	@Test
	void cancelledInvoiceInEnglish() throws Exception {
		setLanguage(Language.EN);
		long invoice = issued(confirm(laura, line(facial, 1)));
		postJson(boss, "/admin/invoices/" + invoice + "/cancel", json("reason", "wrong service"))
			.andExpect(status().isOk());

		String text = pdfText(invoice, "Invoice-2026-0001.pdf");
		assertThat(text).contains("CANCELLED on ", "Reason: wrong service", "Invoice 2026-0001")
			.doesNotContain("STORNIERT");
	}

	@Test
	void languageChangedAfterIssuingKeepsThePdfInGerman() throws Exception {
		setLanguage(Language.DE);
		long invoice = issued(confirm(laura, line(facial, 1)));
		String before = pdfText(invoice, "Rechnung-2026-0001.pdf");
		setLanguage(Language.IT);

		String after = pdfText(invoice, "Rechnung-2026-0001.pdf");
		assertThat(after).isEqualTo(before).contains("Rechnung 2026-0001", "Menge", "Dienstleistung")
			.doesNotContain("Fattura");
	}

	/** Spec ticket-printing, "Copy keeps the invoice language". */
	@Test
	void copyKeepsTheInvoiceLanguage() throws Exception {
		printers.insert("Counter", "192.0.2.1", "local_printer", false, true, true);
		setLanguage(Language.IT);
		long invoice = issued(confirm(laura, line(facial, 1)));
		setLanguage(Language.EN);
		receiptPrinted(invoice);

		as(staff, post("/invoices/" + invoice + "/receipt")).andExpect(status().isCreated());

		List<PrintJob> receipts = receipts(invoice);
		assertThat(receipts).hasSize(2);
		assertThat(receipts.getLast().content()).contains("# *** COPIA ***", "# Fattura n. 2026-0001", "Grazie mille!")
			.doesNotContain("COPY", "Invoice");
	}

	/** Spec ticket-printing, "Copy keeps the logo choice": the German copy is marked KOPIE. */
	@Test
	void germanCopyIsMarkedKopie() throws Exception {
		printers.insert("Counter", "192.0.2.1", "local_printer", false, true, true);
		long invoice = issued(confirm(laura, line(facial, 1)));
		setLanguage(Language.EN);
		receiptPrinted(invoice);

		as(staff, post("/invoices/" + invoice + "/receipt")).andExpect(status().isCreated());

		assertThat(receipts(invoice).getLast().content()).contains("# *** KOPIE ***", "# Rechnungs-Nr. 2026-0001");
	}

	/** The receipt was printed, so a copy may be printed. */
	private void receiptPrinted(long invoice) {
		jdbc.sql("UPDATE print_job SET status = 'printed' WHERE invoice_id = ?").param(invoice).update();
	}

	private List<PrintJob> receipts(long invoice) {
		return jobs.findByInvoice(invoice);
	}

	private String pdfText(long invoice, String fileName) throws Exception {
		byte[] pdf = as(staff, get("/invoices/" + invoice + "/pdf").header(HttpHeaders.ACCEPT, "*/*"))
			.andExpect(status().isOk())
			.andExpect(header().string(HttpHeaders.CONTENT_DISPOSITION, "attachment; filename=\"" + fileName + "\""))
			.andReturn()
			.getResponse()
			.getContentAsByteArray();
		return new PdfTextExtractor(new PdfReader(pdf)).getTextFromPage(1);
	}

}
