package ch.paynesh.pos.qr;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.Test;
import org.openpdf.text.pdf.PdfReader;
import org.openpdf.text.pdf.parser.PdfTextExtractor;

/** Change self-ordering, design D8, task 6.1. */
class QrCardPdfTest {

	private static QrCardPdf.Card card(String token, String title, String subtitle) {
		return new QrCardPdf.Card("https://sonne.paynesh.ch/order/?t=" + token, title, subtitle, "Café Sonne",
				"Scannen, bestellen und bezahlen");
	}

	@Test
	void qrCodesDecodeToTheOrderUrls() throws Exception {
		byte[] pdf = QrCardPdf.render(List.of(card("aaaa1111", "Tisch 2", null), card("bbbb2222", "Tisch 10", "Fenster"),
				card("cccc3333", "Tisch 11", null)));

		assertThat(PdfQrCodes.read(pdf, 1)).containsExactly("https://sonne.paynesh.ch/order/?t=aaaa1111",
				"https://sonne.paynesh.ch/order/?t=bbbb2222", "https://sonne.paynesh.ch/order/?t=cccc3333");
		String text = new PdfTextExtractor(new PdfReader(pdf)).getTextFromPage(1);
		assertThat(text).contains("Tisch 2", "Tisch 10", "Fenster", "Café Sonne", "Scannen, bestellen und bezahlen");
		var size = new PdfReader(pdf).getPageSize(1);
		assertThat(size.getWidth()).isEqualTo(595f, org.assertj.core.data.Offset.offset(1f));
		assertThat(size.getHeight()).isEqualTo(842f, org.assertj.core.data.Offset.offset(1f));
	}

	@Test
	void sixCardsPerPage() {
		List<QrCardPdf.Card> cards = new ArrayList<>();
		for (int i = 1; i <= 7; i++) {
			cards.add(card("tok" + i, "Tisch " + i, null));
		}

		byte[] pdf = QrCardPdf.render(cards);

		assertThat(PdfQrCodes.pages(pdf)).isEqualTo(2);
		assertThat(PdfQrCodes.read(pdf, 1)).hasSize(6);
		assertThat(PdfQrCodes.read(pdf, 2)).containsExactly("https://sonne.paynesh.ch/order/?t=tok7");
	}

}
