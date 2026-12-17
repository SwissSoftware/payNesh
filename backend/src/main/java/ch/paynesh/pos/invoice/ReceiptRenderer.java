package ch.paynesh.pos.invoice;

import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.List;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import ch.paynesh.pos.common.Money;
import ch.paynesh.pos.common.Texts;
import ch.paynesh.pos.common.VatRates;
import ch.paynesh.pos.printing.Printer;
import ch.paynesh.pos.printing.Ticket;
import ch.paynesh.pos.settings.Language;

/**
 * The invoice as a receipt on 80 or 58 mm paper (change add-escpos-printers, design D2), in the invoice language (spec
 * ticket-printing, "Receipt content"; change add-multilanguage-support, design D2). Rendered only from the stored
 * invoice, so a copy shows exactly the same content plus its marker.
 */
@Component
public class ReceiptRenderer {

	private static final DateTimeFormatter DATE = DateTimeFormatter.ofPattern("dd.MM.yyyy");

	private final ZoneId zone;

	private final Texts texts;

	public ReceiptRenderer(@Value("${pos.time-zone}") ZoneId zone, Texts texts) {
		this.zone = zone;
		this.texts = texts;
	}

	/**
	 * {@code copy} adds the copy mark ("KOPIE" in German); a cancelled invoice is always marked as cancelled
	 * ("STORNIERT"). No row is longer than the {@code paper}'s columns (large rows: half of them); longer texts
	 * continue on the next row.
	 */
	public Ticket render(Invoice invoice, boolean copy, Printer.PaperWidth paper, String currency) {
		Language lang = invoice.language();
		var t = new Rows(Ticket.builder(paper));
		int width = paper.columns();
		if (copy) {
			t.large(Ticket.banner(texts.get(lang, "invoice.copyMark"), width / 2));
		}
		if (invoice.status() == Invoice.Status.CANCELLED) {
			t.large(Ticket.banner(texts.get(lang, "invoice.cancelledMark"), width / 2));
		}
		Invoice.Business b = invoice.business();
		// The logo and the switch as they were at issue time (change add-business-logo, design D6).
		if (b.receiptLogo()) {
			t.image(b.logoRef());
		}
		t.large(b.name());
		t.normal(b.street());
		t.normal(b.postalCode() + " " + b.city());
		if (b.phone() != null) {
			t.normal(texts.get(lang, "invoice.phone", b.phone()));
		}
		if (b.email() != null) {
			t.normal(b.email());
		}
		if (b.website() != null) {
			t.normal(b.website());
		}
		t.separator();
		number(t, texts.get(lang, "invoice.receiptNumber", invoice.number()),
				texts.get(lang, "invoice.receiptNumber", "").trim(), invoice.number(), width / 2);
		t.normal(texts.get(lang, "invoice.date", DATE.format(invoice.invoiceDate())));
		// No recipient block for an invoice without customer (change invoices-without-customer, design D3).
		Invoice.CustomerCopy c = invoice.customer();
		if (c != null) {
			t.normal(texts.get(lang, "invoice.customerNumber", String.valueOf(c.number())));
			t.normal(c.name());
			if (c.street() != null) {
				t.normal(c.street());
			}
			if (c.postalCode() != null || c.city() != null) {
				t.normal(((c.postalCode() == null ? "" : c.postalCode()) + " " + (c.city() == null ? "" : c.city()))
					.trim());
			}
		}
		t.separator();
		for (Invoice.Line l : invoice.lines()) {
			amountRows(l.qty() + " x " + l.name(), Money.format(l.amountRappen()), width).forEach(t::normal);
			if (l.qty() > 1) {
				t.normal("    " + texts.get(lang, "invoice.unitPrice", Money.format(l.unitPriceRappen())));
			}
			if (l.note() != null) {
				t.normal("    > " + l.note());
			}
		}
		t.separator();
		total(t, texts.get(lang, "invoice.total", currency), Money.format(invoice.totalRappen()), width / 2);
		if (invoice.vatEnabled()) {
			t.normal("");
			t.normal(texts.get(lang, "invoice.vatNumber", invoice.vatUid()));
			String rateHeader = texts.get(lang, "invoice.vat.rate");
			int rateWidth = width >= 48 ? 9 : Math.max(5, rateHeader.length());
			t.normal(table(rateHeader, texts.get(lang, "invoice.vat.net"), texts.get(lang, "invoice.vat.vat"),
					texts.get(lang, "invoice.vat.gross"), rateWidth, width));
			for (Vat.Row v : invoice.vat()) {
				t.normal(table(VatRates.format(v.ratePermille()) + "%", Money.format(v.netRappen()),
						Money.format(v.vatRappen()), Money.format(v.grossRappen()), rateWidth, width));
			}
		}
		if (invoice.status() == Invoice.Status.CANCELLED) {
			t.separator();
			t.normal(texts.get(lang, "invoice.cancelledOn", DATE.format(invoice.cancelledAt().atZone(zone))));
			t.normal(texts.get(lang, "invoice.reason", invoice.cancelReason()));
		}
		if (b.iban() != null) {
			t.separator();
			t.normal("IBAN " + groups(b.iban()));
			if (b.accountHolder() != null) {
				t.normal(b.accountHolder());
			}
		}
		t.normal("");
		t.normal(texts.get(lang, "invoice.thanksReceipt"));
		return t.build();
	}

	/** Indent of the rows that continue a receipt line, the same as the unit price and note rows. */
	private static final String INDENT = "    ";

	/** {@code left} and {@code right} on one line of {@code width}, {@code right} right-aligned. */
	private static String columns(String left, String right, int width) {
		return left + " ".repeat(Math.max(1, width - left.length() - right.length())) + right;
	}

	/**
	 * The rows of a receipt line: {@code left} and the right-aligned {@code right} on one row if they fit; otherwise the
	 * part of {@code left} that fits beside {@code right}, cut at a space, and the rest on indented rows below, so no
	 * text is lost (change fit-prints-to-58mm-paper, design D4).
	 */
	static List<String> amountRows(String left, String right, int width) {
		int room = Math.max(1, width - right.length() - 1);
		if (left.length() <= room) {
			return List.of(columns(left, right, width));
		}
		int cut = left.lastIndexOf(' ', room);
		String first = cut > 0 ? left.substring(0, cut) : left.substring(0, room);
		String rest = (cut > 0 ? left.substring(cut + 1) : left.substring(room)).strip();
		List<String> rows = new ArrayList<>();
		rows.add(columns(first, right, width));
		wrap(rest, width - INDENT.length()).forEach(r -> rows.add(INDENT + r));
		return rows;
	}

	/**
	 * The invoice number: {@code full} on one large row if it fits; otherwise the wrapped {@code label}, then the
	 * {@code number} on its own row, so the number is never split (design D3).
	 */
	private static void number(Rows t, String full, String label, String number, int width) {
		if (full.length() <= width) {
			t.large(full);
		}
		else {
			t.large(label);
			t.large(number);
		}
	}

	/** The total on one large row if it fits; otherwise the label, then the amount right-aligned below (design D4). */
	private static void total(Rows t, String label, String amount, int width) {
		if (label.length() + 1 + amount.length() <= width) {
			t.large(columns(label, amount, width));
		}
		else {
			t.large(label);
			t.large(pad(amount, width, true));
		}
	}

	/**
	 * Rate, net, VAT, and gross in columns of 9/13/13/13 characters (80 mm), or on 58 mm a rate column as wide as its
	 * header (at least 5) and the rest shared by the other three (design D5).
	 */
	private static String table(String rate, String net, String vat, String gross, int first, int width) {
		int other = (width - first) / 3;
		return pad(rate, first, false) + pad(net, other, true) + pad(vat, other, true) + pad(gross, other, true);
	}

	/** Splits {@code text} into rows of at most {@code width} characters, at spaces where possible. */
	static List<String> wrap(String text, int width) {
		return Ticket.wrap(text, width);
	}

	/** Adds text rows wrapped to the paper: normal rows to its columns, large rows to half of them. */
	private record Rows(Ticket.Builder t) {

		void normal(String text) {
			wrap(text, t.columns()).forEach(t::normal);
		}

		void large(String text) {
			wrap(text, t.columns() / 2).forEach(t::large);
		}

		void image(String ref) {
			t.image(ref);
		}

		void separator() {
			t.separator();
		}

		Ticket build() {
			return t.build();
		}

	}

	private static String pad(String s, int width, boolean right) {
		String p = " ".repeat(Math.max(0, width - s.length()));
		return right ? p + s : s + p;
	}

	private static String groups(String iban) {
		return iban.replaceAll("(.{4})(?!$)", "$1 ");
	}

}
