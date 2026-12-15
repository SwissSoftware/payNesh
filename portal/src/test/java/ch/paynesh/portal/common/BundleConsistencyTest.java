package ch.paynesh.portal.common;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.text.MessageFormat;
import java.util.Map;
import java.util.Properties;
import java.util.TreeMap;
import java.util.TreeSet;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;

/** Every bundle has the keys and placeholders of the English one, as in backend/. */
class BundleConsistencyTest {

	private static final Pattern PLACEHOLDER = Pattern.compile("\\{(\\d+)");

	private static final Pattern SINGLE_APOSTROPHE = Pattern.compile("(?<!')'(?!')");

	@ParameterizedTest
	@ValueSource(strings = { "de", "fr", "it", "es" })
	void bundleHasTheKeysAndPlaceholdersOfTheEnglishOne(String language) throws IOException {
		assertThat(load("_" + language)).isEqualTo(load(""));
	}

	@ParameterizedTest
	@ValueSource(strings = { "", "_de", "_fr", "_it", "_es" })
	void everyTextIsAValidFormat(String suffix) throws IOException {
		properties(suffix).forEach((key, value) -> {
			assertThat(SINGLE_APOSTROPHE.matcher((String) value).find()).as(suffix + " " + key).isFalse();
			assertThat(new MessageFormat((String) value).format(new Object[] { 2, 3, "c", "d", "e" })).isNotBlank();
		});
	}

	/** Key to its placeholders. */
	private static Map<String, TreeSet<String>> load(String suffix) throws IOException {
		var result = new TreeMap<String, TreeSet<String>>();
		properties(suffix).forEach((key, value) -> {
			var placeholders = new TreeSet<String>();
			Matcher matcher = PLACEHOLDER.matcher((String) value);
			while (matcher.find()) {
				placeholders.add(matcher.group(1));
			}
			result.put((String) key, placeholders);
		});
		return result;
	}

	private static Properties properties(String suffix) throws IOException {
		var properties = new Properties();
		try (var in = BundleConsistencyTest.class.getResourceAsStream("/i18n/messages" + suffix + ".properties")) {
			properties.load(new InputStreamReader(in, StandardCharsets.UTF_8));
		}
		assertThat(properties).isNotEmpty();
		return properties;
	}

}
