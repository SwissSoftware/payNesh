package ch.paynesh.pos.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.io.IOException;
import java.util.List;
import java.util.Properties;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.NullAndEmptySource;
import org.junit.jupiter.params.provider.ValueSource;

class PinServiceTest {

	private final PinService pins = new PinService();

	@ParameterizedTest
	@ValueSource(strings = { "1234", "00000", "4711", "12345678" })
	void acceptsFourToEightDigits(String pin) {
		assertThat(PinService.isValidFormat(pin)).isTrue();
	}

	@ParameterizedTest
	@NullAndEmptySource
	@ValueSource(strings = { "123", "123456789", "12a4", " 1234", "12 34", "-1234", "١٢٣٤" })
	void rejectsEverythingElse(String pin) {
		assertThat(PinService.isValidFormat(pin)).isFalse();
	}

	@Test
	void hashIsArgon2idAndVerifies() {
		String hash = pins.hash("4711");
		assertThat(hash).startsWith("$argon2id$").doesNotContain("4711");
		assertThat(pins.matches("4711", hash)).isTrue();
		assertThat(pins.matches("4712", hash)).isFalse();
		assertThat(pins.matches(null, hash)).isFalse();
	}

	@Test
	void samePinGivesDifferentHashes() {
		assertThat(pins.hash("4711")).isNotEqualTo(pins.hash("4711"));
	}

	/** The same file is checked in portal/ (change add-registration-and-trial, design D4). */
	@Test
	void acceptsAndProducesTheHashesOfTheRegistrationService() throws IOException {
		var vector = new Properties();
		try (var in = getClass().getResourceAsStream("/pin-hash-vector.properties")) {
			vector.load(in);
		}
		String hash = vector.getProperty("hash");

		assertThat(pins.matches(vector.getProperty("pin"), hash)).isTrue();
		assertThat(settingsOf(pins.hash("482913"))).isEqualTo(settingsOf(hash));
	}

	/** Algorithm, version, and cost of an encoded hash, without salt and digest. */
	private static List<String> settingsOf(String hash) {
		return List.of(hash.split("\\$")).subList(1, 4);
	}

	@Test
	void refusesToHashInvalidPin() {
		assertThatThrownBy(() -> pins.hash("12")).isInstanceOf(IllegalArgumentException.class);
	}

}
