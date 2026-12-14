package ch.paynesh.pos.settings;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.util.Locale;

import org.junit.jupiter.api.Test;

import tools.jackson.databind.json.JsonMapper;

class LanguageTest {

	private final JsonMapper json = JsonMapper.builder().build();

	@Test
	void jsonRoundTripsLowerCaseCode() {
		assertThat(json.writeValueAsString(Language.FR)).isEqualTo("\"fr\"");
		assertThat(json.readValue("\"fr\"", Language.class)).isEqualTo(Language.FR);
	}

	@Test
	void rejectsUnsupportedCode() {
		assertThatThrownBy(() -> json.readValue("\"pt\"", Language.class)).isInstanceOf(Exception.class);
		assertThat(Language.parseOrNull("pt")).isNull();
	}

	@Test
	void mapsToLocale() {
		assertThat(Language.IT.toLocale()).isEqualTo(Locale.ITALIAN);
		assertThat(Language.ES.toLocale().getLanguage()).isEqualTo("es");
	}

}
