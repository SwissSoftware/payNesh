package ch.paynesh.pos.settings;

import java.util.EnumSet;
import java.util.Map;
import java.util.Set;

import com.fasterxml.jackson.annotation.JsonCreator;
import com.fasterxml.jackson.annotation.JsonValue;

/**
 * Starting combinations of features and terms (spec business-features, "Business templates"; design D4). Only
 * {@link SettingsService} reads them; business logic always asks for features, never for the template.
 */
public enum Template {

	EVENT(EnumSet.of(Feature.TABLES, Feature.STATIONS), Defaults.SERVICE),

	RESTAURANT(EnumSet.of(Feature.TABLES, Feature.STATIONS, Feature.CUSTOMERS, Feature.INVOICES, Feature.SALES_REPORT),
			Defaults.SERVICE),

	SALON(EnumSet.of(Feature.CUSTOMERS, Feature.INVOICES, Feature.SALES_REPORT), Defaults.SALON),

	COUNTER(EnumSet.noneOf(Feature.class), Defaults.COUNTER),

	/**
	 * Set when an admin changes features or terms after applying a template. Cannot be applied itself; its default
	 * terms are those of Event/Restaurant (change add-multilanguage-support, design D5).
	 */
	CUSTOM(null, Defaults.SERVICE);

	private final EnumSet<Feature> features;

	private final Map<Language, Terms> terms;

	Template(EnumSet<Feature> features, Map<Language, Terms> terms) {
		this.features = features;
		this.terms = terms;
	}

	/** A copy of the template's features, or null for {@link #CUSTOM}. */
	public Set<Feature> features() {
		return features == null ? null : EnumSet.copyOf(features);
	}

	/** The template's default terms in {@code language} (design D5). */
	public Terms terms(Language language) {
		return terms.get(language);
	}

	/** Default terms per template and language (change add-multilanguage-support, design D5). */
	private static final class Defaults {

		static final Map<Language, Terms> SERVICE = Map.of(Language.EN, new Terms("Waiter", "Menu", "Send"),
				Language.DE, new Terms("Kellner", "Menü", "Senden"), Language.FR,
				new Terms("Serveur", "Menu", "Envoyer"), Language.IT, new Terms("Cameriere", "Menu", "Invia"),
				Language.ES, new Terms("Camarero", "Menú", "Enviar"));

		static final Map<Language, Terms> SALON = Map.of(Language.EN, new Terms("Staff", "Services", "Confirm"),
				Language.DE, new Terms("Mitarbeiter", "Leistungen", "Bestätigen"), Language.FR,
				new Terms("Collaborateur", "Prestations", "Confirmer"), Language.IT,
				new Terms("Collaboratore", "Servizi", "Conferma"), Language.ES,
				new Terms("Personal", "Servicios", "Confirmar"));

		static final Map<Language, Terms> COUNTER = Map.of(Language.EN, new Terms("Staff", "Menu", "Sell"),
				Language.DE, new Terms("Mitarbeiter", "Menü", "Verkaufen"), Language.FR,
				new Terms("Collaborateur", "Menu", "Vendre"), Language.IT, new Terms("Collaboratore", "Menu", "Vendi"),
				Language.ES, new Terms("Personal", "Menú", "Vender"));

	}

	@JsonValue
	public String dbValue() {
		return name().toLowerCase();
	}

	@JsonCreator
	public static Template fromDb(String value) {
		return valueOf(value.toUpperCase());
	}

}
