package ch.paynesh.pos.settings;

import java.util.Currency;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.stream.Collectors;

/** The ISO currencies supported by the running Java currency database. */
public final class CurrencyOptions {

	public record Option(String code, String name) {
	}

	private static final Map<String, Currency> BY_CODE = Currency.getAvailableCurrencies()
		.stream()
		.filter(currency -> !currency.getCurrencyCode().equals("XXX"))
		.collect(Collectors.toUnmodifiableMap(Currency::getCurrencyCode, currency -> currency));

	private static final List<Option> OPTIONS = BY_CODE.values()
		.stream()
		.map(currency -> new Option(currency.getCurrencyCode(), currency.getDisplayName(Locale.ENGLISH)))
		.sorted(java.util.Comparator.comparing(Option::name).thenComparing(Option::code))
		.toList();

	private CurrencyOptions() {
	}

	public static List<Option> all() {
		return OPTIONS;
	}

	public static boolean contains(String code) {
		return code != null && BY_CODE.containsKey(code);
	}

}