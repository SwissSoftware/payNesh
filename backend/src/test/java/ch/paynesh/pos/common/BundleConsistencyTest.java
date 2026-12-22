package ch.paynesh.pos.common;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.util.Locale;
import java.util.List;
import java.util.Map;
import java.util.Properties;
import java.util.Set;
import java.util.TreeMap;
import java.util.TreeSet;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.support.TestTexts;

/**
 * Every language bundle has exactly the keys of {@code messages.properties} and the same {@code {n}} placeholders per
 * key (change add-multilanguage-support, design D10, task 2.2).
 */
class BundleConsistencyTest {

	private static final Pattern PLACEHOLDER = Pattern.compile("\\{(\\d+)");

	/** A single apostrophe; MessageFormat needs '' for a literal one. */
	private static final Pattern SINGLE_APOSTROPHE = Pattern.compile("(?<!')'(?!')");

	@ParameterizedTest
	@ValueSource(strings = { "de", "fr", "it", "es" })
	void bundleHasTheKeysAndPlaceholdersOfTheEnglishOne(String language) throws IOException {
		Map<String, String> english = load("i18n/messages.properties");
		Map<String, String> other = load("i18n/messages_" + language + ".properties");

		assertThat(differences(english, other)).isEmpty();
	}

	@ParameterizedTest
	@ValueSource(strings = { "", "_de", "_fr", "_it", "_es" })
	void apostrophesAreDoubled(String suffix) throws IOException {
		load("i18n/messages" + suffix + ".properties").forEach(
				(key, value) -> assertThat(SINGLE_APOSTROPHE.matcher(value).find()).as(suffix + " " + key).isFalse());
	}

	@Test
	void everyTextFormatsInEveryLanguage() throws IOException {
		var texts = TestTexts.messageSource();
		Set<String> keys = load("i18n/messages.properties").keySet();
		for (Language language : Language.values()) {
			for (String key : keys) {
				assertThat(texts.getMessage(key, new Object[] { 2, "b", "c" }, language.toLocale())).as(key)
					.isNotBlank();
			}
		}
	}

	/**
	 * Change self-ordering, task 5.1: the ticket marks and the guest messages exist in every language, and the paid
	 * mark starts with "SELFORDER" (compared in lower case) everywhere so staff recognize it whatever the business language.
	 */
	@Test
	void selfOrderingKeysExistInEveryLanguage() throws IOException {
		List<String> keys = List.of("ticket.selfOrderPaid", "ticket.counterPickup", "error.guest.notAvailable",
				"error.guest.invalidCode", "error.guest.scanTableCode", "error.guest.orderWithStaff",
				"error.guest.tooManyRequests", "validation.guest.nameRequired", "error.feature.off.selfOrdering");
		for (String suffix : List.of("", "_de", "_fr", "_it", "_es")) {
			var bundle = load("i18n/messages" + suffix + ".properties");
			assertThat(bundle).as(suffix).containsKeys(keys.toArray(String[]::new));
			assertThat(bundle.get("ticket.selfOrderPaid")).as(suffix).startsWith("selforder ");
		}
	}

	/** The check catches a key that is missing in one file (task 2.2). */
	@Test
	void aMissingKeyIsReported() {
		var english = new TreeMap<>(Map.of("a", "A {0}", "b", "B"));
		var german = new TreeMap<>(Map.of("a", "A {0}"));
		var placeholders = new TreeMap<>(Map.of("a", "A", "b", "B"));

		assertThat(differences(english, german)).containsExactly("missing: b");
		assertThat(differences(english, placeholders)).containsExactly("placeholders of a: [0] vs []");
	}

	static Set<String> differences(Map<String, String> reference, Map<String, String> other) {
		Set<String> problems = new TreeSet<>();
		for (String key : reference.keySet()) {
			if (!other.containsKey(key)) {
				problems.add("missing: " + key);
			}
			else if (!placeholders(reference.get(key)).equals(placeholders(other.get(key)))) {
				problems.add("placeholders of " + key + ": " + placeholders(reference.get(key)) + " vs "
						+ placeholders(other.get(key)));
			}
		}
		for (String key : other.keySet()) {
			if (!reference.containsKey(key)) {
				problems.add("extra: " + key);
			}
		}
		return problems;
	}

	private static Set<String> placeholders(String value) {
		Set<String> found = new TreeSet<>();
		Matcher m = PLACEHOLDER.matcher(value);
		while (m.find()) {
			found.add(m.group(1));
		}
		return found;
	}

	private static Map<String, String> load(String resource) throws IOException {
		var properties = new Properties();
		try (InputStream in = BundleConsistencyTest.class.getClassLoader().getResourceAsStream(resource)) {
			assertThat(in).as(resource).isNotNull();
			properties.load(new InputStreamReader(in, StandardCharsets.UTF_8));
		}
		Map<String, String> map = new TreeMap<>();
		properties.forEach((k, v) -> map.put(k.toString(), v.toString().toLowerCase(Locale.ROOT)));
		return map;
	}

}
