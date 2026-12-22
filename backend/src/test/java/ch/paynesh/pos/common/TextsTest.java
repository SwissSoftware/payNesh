package ch.paynesh.pos.common;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;
import org.springframework.context.NoSuchMessageException;

import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.support.TestTexts;

/** The message bundles behind {@link Texts} (change add-multilanguage-support, design D3, task 2.1). */
class TextsTest {

	private final Texts texts = TestTexts.texts(Language.DE);

	@Test
	void returnsTheTextInTheRequestedLanguage() {
		assertThat(texts.get(Language.FR, "invoice.copyMark")).isEqualTo("COPIE");
		assertThat(texts.get(Language.FR, "invoice.title", "2026-0001")).isEqualTo("Facture 2026-0001");
		assertThat(texts.get(Language.EN, "error.auth.invalidCredentials")).isEqualTo("Invalid credentials");
	}

	@Test
	void currentUsesTheBusinessLanguage() {
		assertThat(texts.current("ticket.cancelMark")).isEqualTo("STORNO");
	}

	@Test
	void floorPlanPdfTexts() {
		assertThat(texts.get(Language.DE, "floorPlan.title", "Café Nesh")).isEqualTo("Café Nesh – Tischplan");
		assertThat(texts.get(Language.DE, "floorPlan.fileName")).isEqualTo("Tischplan.pdf");
		assertThat(texts.get(Language.FR, "floorPlan.entrance")).isEqualTo("Entrée");
	}

	@Test
	void missingKeyFails() {
		assertThatThrownBy(() -> texts.get(Language.FR, "no.such.key")).isInstanceOf(NoSuchMessageException.class);
	}

	@Test
	void apostrophesAndChoicesAreFormatted() {
		assertThat(texts.get(Language.FR, "validation.businessName.required"))
			.isEqualTo("Le nom de l'entreprise est obligatoire");
		assertThat(texts.get(Language.EN, "error.printer.openTickets", 1)).startsWith("The printer has 1 open ticket:");
		assertThat(texts.get(Language.DE, "error.printer.openTickets", 3)).startsWith("Der Drucker hat 3 offene Bons:");
	}

	@Test
	void idsKeepTheirDigits() {
		assertThat(texts.get(Language.EN, "validation.printer.unknownCategory", 1234567L))
			.isEqualTo("Unknown category: 1234567");
	}

	@Test
	void nestedTextsAreResolved() {
		var text = new ApiException.Text("ticket.printsTickets", new ApiException.Text("ticket.noCategories"));
		assertThat(texts.get(Language.IT, text)).isEqualTo("Stampa comande: nessuna categoria");
	}

}
