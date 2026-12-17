package ch.paynesh.pos.invoice;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.List;

import org.junit.jupiter.api.Test;

import ch.paynesh.pos.printing.Printer;
import ch.paynesh.pos.printing.Ticket;
import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.support.TestTexts;

class ReceiptRenderingTest {

	private final ReceiptRenderer renderer = new ReceiptRenderer(ZoneId.of("Europe/Zurich"), TestTexts.texts());

	private static final Invoice.Business BUSINESS = new Invoice.Business("Kosmetik Aurora", "Bahnhofstrasse 1",
			"3000", "Bern", "031 123 45 67", null, null, "CH9300762011623852957", "Aurora GmbH", null, false);

	private static final Invoice.CustomerCopy LAURA = new Invoice.CustomerCopy(42, "Laura Meier", "Bahnhofstrasse 5",
			"3000", "Bern");

	private Ticket render(Invoice invoice, boolean copy) {
		return renderer.render(invoice, copy, Printer.PaperWidth.MM80, "CHF");
	}

	@Test
	void receiptWithoutVat() {
		assertThat(render(invoice(false, Invoice.Status.OPEN), false).encode()).isEqualTo("""
				# Kosmetik Aurora
				  Bahnhofstrasse 1
				  3000 Bern
				  Tel. 031 123 45 67
				  ------------------------------------------------
				# Rechnungs-Nr. 2026-0042
				  Datum 13.11.2026
				  Kunde Nr. 42
				  Laura Meier
				  Bahnhofstrasse 5
				  3000 Bern
				  ------------------------------------------------
				  1 x Facial                                120.00
				      > sensitive skin
				  2 x Eyebrow tint                           50.00
				      à 25.00
				  ------------------------------------------------
				# Total CHF         170.00
				  ------------------------------------------------
				  IBAN CH93 0076 2011 6238 5295 7
				  Aurora GmbH
				 \s
				  Vielen Dank!""");
	}

	@Test
	void receiptUsesTheSelectedCurrency() {
		String text = renderer.render(invoice(false, Invoice.Status.OPEN), false, Printer.PaperWidth.MM80, "USD")
			.encode();
		assertThat(text).contains("# Total USD         170.00").doesNotContain("Total CHF");
	}

	/** Change invoices-without-customer, design D3: no recipient block, everything else unchanged. */
	@Test
	void receiptWithoutCustomerHasNoRecipient() {
		Invoice withCustomer = invoice(false, Invoice.Status.OPEN);
		Invoice without = new Invoice(withCustomer.id(), withCustomer.number(), withCustomer.orderId(), null,
				withCustomer.invoiceDate(), withCustomer.issuedAt(), withCustomer.issuedByName(), withCustomer.business(),
				null, false, null, withCustomer.totalRappen(), withCustomer.status(), null, null, null,
				withCustomer.lines(), withCustomer.vat(), withCustomer.payments(), withCustomer.language());
		String text = render(without, false).encode();
		assertThat(text).contains("# Kosmetik Aurora", "# Rechnungs-Nr. 2026-0042", "Datum 13.11.2026", "1 x Facial",
				"# Total CHF         170.00")
			.doesNotContain("Kunde Nr.", "Laura Meier", "Bahnhofstrasse 5");
		assertThat(text.lines().count()).isEqualTo(render(withCustomer, false).encode().lines().count() - 4);
	}

	@Test
	void receiptWithVatShowsUidAndRates() {
		String text = render(invoice(true, Invoice.Status.OPEN), false).encode();
		assertThat(text).contains("""
				# Total CHF         170.00
				 \s
				  MWST-Nr. CHE-116.281.710 MWST
				  Satz             Netto         MWST       Brutto
				  8.1%            157.26        12.74       170.00
				""");
	}

	@Test
	void copyIsMarkedKopie() {
		String text = render(invoice(false, Invoice.Status.PAID), true).encode();
		assertThat(text).startsWith("# *** KOPIE ***\n# Kosmetik Aurora\n");
	}

	@Test
	void cancelledReceiptIsMarkedStorniertWithTheReason() {
		String text = render(invoice(false, Invoice.Status.CANCELLED), true).encode();
		assertThat(text).startsWith("# *** KOPIE ***\n# *** STORNIERT ***\n# Kosmetik Aurora\n");
		assertThat(text).contains("  Storniert am 14.11.2026\n  Grund: wrong service\n");
	}

	// --- logo (change add-business-logo)

	private static final String LOGO = "0123456789abcdef0123456789abcdef.png";

	@Test
	void logoOnReceiptsPrintsTheLogoFirstAfterTheBanners() {
		Invoice invoice = withBusiness(invoice(false, Invoice.Status.CANCELLED), LOGO, true);
		assertThat(render(invoice, false).encode()).startsWith("# *** STORNIERT ***\n@ " + LOGO
				+ "\n# Kosmetik Aurora\n");
		assertThat(render(invoice, true).encode())
			.startsWith("# *** KOPIE ***\n# *** STORNIERT ***\n@ " + LOGO + "\n# Kosmetik Aurora\n");
		assertThat(render(withBusiness(invoice(false, Invoice.Status.OPEN), LOGO, true), false).encode())
			.startsWith("@ " + LOGO + "\n# Kosmetik Aurora\n");
	}

	@Test
	void logoIsNotPrintedWhileLogoOnReceiptsIsOff() {
		String text = render(withBusiness(invoice(false, Invoice.Status.OPEN), LOGO, false), false).encode();
		assertThat(text).startsWith("# Kosmetik Aurora\n").doesNotContain("@ ");
	}

	@Test
	void logoOnReceiptsWithoutLogoPrintsNoLogo() {
		String text = render(withBusiness(invoice(false, Invoice.Status.OPEN), null, true), false).encode();
		assertThat(text).isEqualTo(render(invoice(false, Invoice.Status.OPEN), false).encode());
	}

	private static Invoice withBusiness(Invoice i, String logoRef, boolean logoOnReceipts) {
		var b = i.business();
		var business = new Invoice.Business(b.name(), b.street(), b.postalCode(), b.city(), b.phone(), b.email(),
				b.website(), b.iban(), b.accountHolder(), logoRef, logoOnReceipts);
		return new Invoice(i.id(), i.number(), i.orderId(), i.customerId(), i.invoiceDate(), i.issuedAt(),
				i.issuedByName(), business, i.customer(), i.vatEnabled(), i.vatUid(), i.totalRappen(), i.status(),
				i.cancelledAt(), i.cancelledByName(), i.cancelReason(), i.lines(), i.vat(), i.payments(), i.language());
	}

	// --- receipt rows fit the paper (change fit-prints-to-58mm-paper)

	private String render58(Invoice invoice) {
		return renderer.render(invoice, false, Printer.PaperWidth.MM58, "CHF").encode();
	}

	/** Scenario "Invoice number on 58 mm paper". */
	@Test
	void invoiceNumberOn58mmPaperGetsItsOwnRow() {
		assertThat(render58(variant(invoice(false, Invoice.Status.OPEN), "2026-0001", null, null)))
			.contains("\n# Rechnungs-Nr.\n# 2026-0001\n");
	}

	/** Scenario "Invoice number on 80 mm paper". */
	@Test
	void invoiceNumberOn80mmPaperStaysOnOneRow() {
		assertThat(render(variant(invoice(false, Invoice.Status.OPEN), "2026-0001", null, null), false).encode())
			.contains("\n# Rechnungs-Nr. 2026-0001\n");
	}

	/** Scenario "Long item name is not shortened". */
	@Test
	void longItemNameIsNotShortened() {
		var line = new Invoice.Line(1, "Gesichtsbehandlung Deluxe mit Massage", "Face", 1, 12000, 81, 12000, null);
		String text = render58(variant(invoice(false, Invoice.Status.OPEN), null, List.of(line), null));
		assertThat(text).contains("""
				  1 x Gesichtsbehandlung    120.00
				      Deluxe mit Massage
				""").doesNotContain(".  ");
		assertThat(ReceiptRenderer.amountRows("1 x " + "Very long treatment name ".repeat(3).trim(), "120.00", 48))
			.containsExactly("1 x Very long treatment name Very long    120.00", "    treatment name Very long treatment name");
	}

	/** Scenario "Four-digit total on 58 mm paper". */
	@Test
	void fourDigitTotalOn58mmPaperPutsTheAmountOnItsOwnRow() {
		String text = render58(variant(invoice(false, Invoice.Status.OPEN), null, null, 123450L));
		assertThat(text).contains("\n# Total CHF\n#          1234.50\n");
		assertThat(render(variant(invoice(false, Invoice.Status.OPEN), null, null, 123450L), false).encode())
			.contains("\n# Total CHF        1234.50\n");
	}

	@Test
	void italianVatTableFits58mmPaper() {
		Invoice italian = variant(invoice(true, Invoice.Status.OPEN), null, null, null);
		italian = new Invoice(italian.id(), italian.number(), italian.orderId(), italian.customerId(),
				italian.invoiceDate(), italian.issuedAt(), italian.issuedByName(), italian.business(), italian.customer(),
				true, italian.vatUid(), italian.totalRappen(), italian.status(), null, null, null, italian.lines(),
				italian.vat(), italian.payments(), Language.IT);
		String text = render58(italian);
		assertThat(text).contains("  Aliquota   Netto     IVA   Lordo\n  8.1%      157.26   12.74  170.00\n");
		assertThat(Ticket.decode(text).rows()).allSatisfy(
				row -> assertThat(row.text().length()).as(row.text()).isLessThanOrEqualTo(row.large() ? 16 : 32));
	}

	/**
	 * Change add-escpos-printers, spec ticket-printing "ESC/POS ticket content", scenario "58 mm paper", in every
	 * language, as copy and cancelled, with the number label of a printer with a long name.
	 */
	@Test
	void receiptOn58mmPaperKeepsRowsWithin32CharactersAndPricesRightAligned() {
		for (Language language : Language.values()) {
			for (Invoice.Status status : List.of(Invoice.Status.OPEN, Invoice.Status.CANCELLED)) {
				for (boolean copy : List.of(false, true)) {
					Invoice i = withLongAddress(invoice(true, status));
					i = new Invoice(i.id(), "2026-0001", i.orderId(), i.customerId(), i.invoiceDate(), i.issuedAt(),
							i.issuedByName(), i.business(), i.customer(), i.vatEnabled(), i.vatUid(), i.totalRappen(),
							i.status(), i.cancelledAt(), i.cancelledByName(), i.cancelReason(), i.lines(), i.vat(),
							i.payments(), language);
					List<Ticket.Row> rows = renderer.render(i, copy, Printer.PaperWidth.MM58, "CHF")
						.numbered("Kasse Terrasse", 142, Printer.PaperWidth.MM58)
						.rows();
					String what = language + " " + status + (copy ? " copy" : "");
					assertThat(rows).as(what)
						.allSatisfy(row -> assertThat(row.text().length()).as(what + ": " + row.text())
							.isLessThanOrEqualTo(row.large() ? 16 : 32));
					assertThat(rows).as(what).extracting(Ticket.Row::text)
						.startsWith("KASSE TERRASSE", "0142")
						.anySatisfy(text -> assertThat(text).contains("2026-0001"));
				}
			}
		}
		Invoice invoice = withLongAddress(invoice(true, Invoice.Status.OPEN));
		String text = renderer.render(invoice, false, Printer.PaperWidth.MM58, "CHF").encode();
		assertThat(text).contains("""
				  --------------------------------
				  1 x Facial                120.00
				      > sensitive skin
				  2 x Eyebrow tint           50.00
				      à 25.00
				  --------------------------------
				# Total CHF 170.00
				""");
		assertThat(text).contains("  Satz     Netto     MWST   Brutto\n  8.1%    157.26    12.74   170.00");
		assertThat(text).contains("  Kosmetik Aurora Beauty and\n  Wellness Lounge Bern\n");
	}

	@Test
	void receiptOn80mmPaperIsUnchanged() {
		Invoice invoice = invoice(true, Invoice.Status.OPEN);
		assertThat(renderer.render(invoice, false, Printer.PaperWidth.MM80, "CHF").encode())
			.isEqualTo(render(invoice, false).encode());
	}

	private static Invoice withLongAddress(Invoice i) {
		Invoice.Business b = i.business();
		var business = new Invoice.Business(b.name(), b.street(), b.postalCode(), b.city(), b.phone(),
				"Kosmetik Aurora Beauty and Wellness Lounge Bern", b.website(), b.iban(), b.accountHolder(), b.logoRef(),
				b.receiptLogo());
		return new Invoice(i.id(), i.number(), i.orderId(), i.customerId(), i.invoiceDate(), i.issuedAt(),
				i.issuedByName(), business, i.customer(), i.vatEnabled(), i.vatUid(), i.totalRappen(), i.status(),
				i.cancelledAt(), i.cancelledByName(), i.cancelReason(), i.lines(), i.vat(), i.payments(), i.language());
	}

	private static Invoice invoice(boolean vat, Invoice.Status status) {
		var lines = List.of(new Invoice.Line(1, "Facial", "Face", 1, 12000, 81, 12000, "sensitive skin"),
				new Invoice.Line(2, "Eyebrow tint", "Face", 2, 2500, 81, 5000, null));
		var vatRows = vat ? List.of(new Vat.Row(81, 17000, 15726, 1274)) : List.<Vat.Row>of();
		boolean cancelled = status == Invoice.Status.CANCELLED;
		return new Invoice(1, "2026-0042", 7, 3L, LocalDate.of(2026, 11, 13), Instant.parse("2026-11-13T10:00:00Z"),
				"Anna", BUSINESS, LAURA, vat, vat ? "CHE-116.281.710 MWST" : null, 17000, status,
				cancelled ? Instant.parse("2026-11-13T23:30:00Z") : null, cancelled ? "Boss" : null,
				cancelled ? "wrong service" : null, lines, vatRows, List.of(), Language.DE);
	}

	/** {@code invoice} with another number, lines, or total; null keeps the value. */
	private static Invoice variant(Invoice i, String number, List<Invoice.Line> lines, Long totalRappen) {
		return new Invoice(i.id(), number != null ? number : i.number(), i.orderId(), i.customerId(), i.invoiceDate(),
				i.issuedAt(), i.issuedByName(), i.business(), i.customer(), i.vatEnabled(), i.vatUid(),
				totalRappen != null ? totalRappen : i.totalRappen(), i.status(), i.cancelledAt(), i.cancelledByName(),
				i.cancelReason(), lines != null ? lines : i.lines(), i.vat(), i.payments(), i.language());
	}

}
