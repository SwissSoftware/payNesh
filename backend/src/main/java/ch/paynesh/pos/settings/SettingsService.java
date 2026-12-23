package ch.paynesh.pos.settings;

import java.time.Clock;
import java.util.Collections;
import java.util.EnumSet;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;
import java.util.concurrent.atomic.AtomicReference;
import java.util.regex.Pattern;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;

import ch.paynesh.pos.business.PerBusiness;
import ch.paynesh.pos.business.PerBusinessState;
import ch.paynesh.pos.common.ApiException;

/**
 * Features, template, terms (spec business-features) and business details (spec venue-mode). The features are cached
 * for the feature gate and refreshed after each committed change; this backend runs as a single instance on site
 * (design D2 of add-pos-ordering-system), and keeps one cache per business when it is shared by hosted businesses
 * (change share-hosted-backend, design D6).
 */
@Service
public class SettingsService {

	private static final Pattern EMAIL = Pattern.compile("[^@\\s]+@[^@\\s]+\\.[^@\\s]+");

	private final SettingsRepository repository;

	private final Clock clock;

	private final LogoStore logos;

	private final boolean hosted;

	private final PerBusiness<AtomicReference<Set<Feature>>> cachedFeatures;

	public SettingsService(SettingsRepository repository, Clock clock, LogoStore logos,
			@Value("${pos.hosted:false}") boolean hosted, PerBusinessState perBusiness) {
		this.cachedFeatures = perBusiness.create(AtomicReference::new);
	private final String businessCode;

	private volatile Set<Feature> cachedFeatures;

	public SettingsService(SettingsRepository repository, Clock clock, LogoStore logos,
			@Value("${pos.hosted:false}") boolean hosted, @Value("${pos.business-code:}") String businessCode) {
		this.repository = repository;
		this.clock = clock;
		this.logos = logos;
		this.hosted = hosted;
		this.businessCode = businessCode;
	}

	/**
	 * Whether {@code self-ordering} can be switched on: only on hosted installations, which guests and the payment
	 * provider reach from the internet (spec business-features, "Self-ordering only on hosted installations"; design
	 * D11).
	 */
	public boolean selfOrderingAvailable() {
		return hosted;
	}

	public Settings get() {
		return repository.get();
	}

	/** The business name for printed documents, or the business code while no name is set. */
	public String businessName() {
		return businessName(get());
	}

	/** {@link #businessName()} from already read {@code settings}. */
	public String businessName(Settings settings) {
		String name = settings.businessName();
		return name != null && !name.isBlank() ? name : businessCode;
	}

	/** The business language (change add-multilanguage-support, design D1). */
	public Language language() {
		return repository.language();
	}

	/** The enabled features, read-only. */
	public Set<Feature> features() {
		AtomicReference<Set<Feature>> cache = cachedFeatures.get();
		Set<Feature> features = cache.get();
		if (features == null) {
			features = Collections.unmodifiableSet(EnumSet.copyOf(withNone(repository.get().features())));
			cache.set(features);
		}
		return features;
	}

	public boolean enabled(Feature feature) {
		return features().contains(feature);
	}

	/** Rejects the request with 409 {@code feature_disabled} unless the feature is on (design D2). */
	public void require(Feature feature) {
		if (!enabled(feature)) {
			throw FeatureGate.disabled(feature);
		}
	}

	/** Forgets the cached features of every business, e.g. after tests reset the settings row. */
	public void clearCache() {
		cachedFeatures.clear();
	}

	/**
	 * The input of {@link #updateDetails}; blank strings count as not set. Null {@code logoOnReceipts},
	 * {@code logoOnTickets}, {@code currency}, or {@code language} keeps the current value, so older apps do not reset
	 * them (change add-business-logo, D2).
	 */
	public record DetailsInput(String businessName, String street, String postalCode, String city, String phone,
			String email, String website, String iban, String accountHolder, boolean vatEnabled, String vatUid,
			Boolean logoOnReceipts, Boolean logoOnTickets, String currency, String language) {

		public DetailsInput(String businessName, String street, String postalCode, String city, String phone, String email,
				String website, String iban, String accountHolder, boolean vatEnabled, String vatUid,
				Boolean logoOnReceipts, Boolean logoOnTickets) {
			this(businessName, street, postalCode, city, phone, email, website, iban, accountHolder, vatEnabled, vatUid,
					logoOnReceipts, logoOnTickets, null, null);
		}
	}

	@Transactional
	public Settings updateDetails(DetailsInput in) {
		Settings current = repository.lockForUpdate();
		Map<String, ApiException.Text> errors = new LinkedHashMap<>();
		String name = text(in.businessName(), "businessName", 80, errors);
		String street = text(in.street(), "street", 80, errors);
		String postalCode = text(in.postalCode(), "postalCode", 10, errors);
		String city = text(in.city(), "city", 60, errors);
		String phone = text(in.phone(), "phone", 30, errors);
		String email = text(in.email(), "email", 120, errors);
		String website = text(in.website(), "website", 120, errors);
		String accountHolder = text(in.accountHolder(), "accountHolder", 80, errors);
		String currency = in.currency() == null ? current.currency() : in.currency().trim();
		if (!CurrencyOptions.contains(currency)) {
			errors.put("currency", text("validation.currency.invalid"));
		}
		Language language = in.language() == null ? current.language() : Language.parseOrNull(in.language().trim());
		if (language == null) {
			errors.put("language", text("validation.language.unsupported"));
		}
		if (name == null) {
			errors.putIfAbsent("businessName", text("validation.businessName.required"));
		}
		if (current.has(Feature.INVOICES)) {
			if (street == null) {
				errors.putIfAbsent("street", text("validation.street.requiredForInvoices"));
			}
			if (postalCode == null) {
				errors.putIfAbsent("postalCode", text("validation.postalCode.requiredForInvoices"));
			}
			if (city == null) {
				errors.putIfAbsent("city", text("validation.city.requiredForInvoices"));
			}
		}
		if (email != null && !EMAIL.matcher(email).matches()) {
			errors.putIfAbsent("email", text("validation.email.invalid"));
		}
		String iban = null;
		String ibanInput = blankToNull(in.iban());
		if (ibanInput != null) {
			iban = SwissIds.normalizeIban(ibanInput);
			if (iban == null) {
				errors.put("iban", text("validation.iban.invalid"));
			}
		}
		String uid = null;
		String uidInput = blankToNull(in.vatUid());
		if (uidInput != null) {
			uid = SwissIds.normalizeVatUid(uidInput);
			if (uid == null) {
				errors.put("vatUid", text("validation.vatUid.invalid"));
			}
		}
		if (in.vatEnabled() && uidInput == null) {
			errors.put("vatUid", text("validation.vatUid.requiredForVat"));
		}
		if (!errors.isEmpty()) {
			throw ApiException.validation(errors);
		}
		if (!current.currency().equals(currency) && repository.hasOrders()) {
			throw ApiException.conflict("error.currency.locked").with("code", "currency_locked");
		}
		repository.updateDetails(new Settings(current.features(), current.template(), current.terms(), name, street,
				postalCode, city, phone, email, website, iban, accountHolder, in.vatEnabled(), uid, current.logoRef(),
				in.logoOnReceipts() != null ? in.logoOnReceipts() : current.logoOnReceipts(),
				in.logoOnTickets() != null ? in.logoOnTickets() : current.logoOnTickets(), currency,
				current.language()), clock.instant());
		if (language != current.language()) {
			repository.updateLanguageAndTerms(language, termsAfterLanguageChange(current, language), clock.instant());
		}
		return repository.get();
	}

	/**
	 * Sets language and default terms of a new installation (change add-registration-and-trial, design D7). Only for a
	 * database without staff; see {@code InitialAdminSeeder}.
	 */
	@Transactional
	public void initializeLanguage(Language language) {
		Settings current = repository.lockForUpdate();
		repository.updateLanguageAndTerms(language, termsAfterLanguageChange(current, language), clock.instant());
	}

	/**
	 * Terms still equal to the active template's defaults in the old language get the defaults in the new one; renamed
	 * terms stay (spec business-features, "Configurable terms"; change add-multilanguage-support, design D5).
	 */
	static Terms termsAfterLanguageChange(Settings current, Language language) {
		Template template = current.template();
		return current.terms().relabel(template.terms(current.language()), template.terms(language));
	}

	public boolean currencyChangeAllowed() {
		return !repository.hasOrders();
	}

	/**
	 * Stores the uploaded logo, then points the settings at it (change add-business-logo, design D2). A rejected file
	 * throws before the row is touched, so the current logo stays. The old file is kept (design D4).
	 */
	@Transactional
	public Settings replaceLogo(byte[] upload) {
		String ref = logos.store(upload);
		repository.lockForUpdate();
		repository.updateLogoRef(ref, clock.instant());
		return repository.get();
	}

	/** Clears the logo for future invoices and tickets; the file stays on disk (design D4). */
	@Transactional
	public Settings removeLogo() {
		repository.lockForUpdate();
		repository.updateLogoRef(null, clock.instant());
		return repository.get();
	}

	/**
	 * Switches features on and off (spec business-features). Rejects sets that break a dependency. The applied
	 * template is kept. Existing data is never touched. The row lock waits for running order sends,
	 * which hold a shared lock on the same row (design D3).
	 */
	@Transactional
	public Settings updateFeatures(Set<Feature> requested) {
		Settings current = repository.lockForUpdate();
		Set<Feature> features = EnumSet.copyOf(withNone(requested));
		checkDependencies(current.features(), features);
		if (features.contains(Feature.SELF_ORDERING) && !current.has(Feature.SELF_ORDERING) && !hosted) {
			throw ApiException.of(HttpStatus.BAD_REQUEST, "error.feature.selfOrderingHostedOnly")
				.field(Feature.SELF_ORDERING.key(), "error.feature.selfOrderingHostedOnly");
		}
		if (!features.equals(current.features())) {
			repository.updateFeaturesAndTerms(features, current.template(), current.terms(), clock.instant());
			refreshAfterCommit();
		}
		return repository.get();
	}

	/** Renames the three terms (spec business-features, "Configurable terms"). The applied template is kept. */
	@Transactional
	public Settings updateTerms(Terms requested) {
		Settings current = repository.lockForUpdate();
		Map<String, ApiException.Text> errors = new LinkedHashMap<>();
		Terms terms = new Terms(term(requested.waiter(), "waiter", errors), term(requested.items(), "items", errors),
				term(requested.send(), "send", errors));
		if (!errors.isEmpty()) {
			throw ApiException.validation(errors);
		}
		if (!terms.equals(current.terms())) {
			repository.updateFeaturesAndTerms(current.features(), current.template(), terms, clock.instant());
		}
		return repository.get();
	}

	/**
	 * Sets features and terms from a template in one step (spec business-features, "Business templates"); the terms in
	 * the business language (change add-multilanguage-support, design D5).
	 */
	@Transactional
	public Settings applyTemplate(Template template) {
		if (template == Template.CUSTOM) {
			throw ApiException.validation("template", "validation.template.custom");
		}
		Settings current = repository.lockForUpdate();
		// Templates own only the original five features; inventory and self-ordering keep their state (change
		// add-optional-inventory, design D4; change self-ordering, design D11).
		Set<Feature> features = template.features();
		for (Feature kept : EnumSet.of(Feature.INVENTORY, Feature.SELF_ORDERING)) {
			features.remove(kept);
			if (current.has(kept)) {
				features.add(kept);
			}
		}
		repository.updateFeaturesAndTerms(features, template, template.terms(current.language()), clock.instant());
		refreshAfterCommit();
		return repository.get();
	}

	/** Called by every order send before it saves the order; see {@link SettingsRepository#lockFeaturesForShare()}. */
	public Set<Feature> lockFeaturesForOrder() {
		return repository.lockFeaturesForShare();
	}

	/**
	 * Names the first broken dependency (spec business-features, "Feature dependencies"). If the admin is switching
	 * off the needed feature, the message asks to switch off the dependent one first.
	 */
	private static void checkDependencies(Set<Feature> current, Set<Feature> requested) {
		for (Feature feature : requested) {
			Feature needed = feature.requires().orElse(null);
			if (needed != null && !requested.contains(needed)) {
				String key = current.contains(needed) ? "error.feature.switchOffFirst" : "error.feature.needs";
				throw ApiException.of(HttpStatus.BAD_REQUEST, key, feature.key(), needed.key())
					.field(feature.key(), key, feature.key(), needed.key());
			}
		}
	}

	private void refreshAfterCommit() {
		AtomicReference<Set<Feature>> cache = cachedFeatures.get();
		if (TransactionSynchronizationManager.isSynchronizationActive()) {
			TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
				@Override
				public void afterCompletion(int status) {
					cache.set(null);
				}
			});
		}
		else {
			cache.set(null);
		}
	}

	private static Set<Feature> withNone(Set<Feature> features) {
		return features.isEmpty() ? EnumSet.noneOf(Feature.class) : features;
	}

	private static String term(String value, String field, Map<String, ApiException.Text> errors) {
		String v = blankToNull(value);
		if (v == null) {
			errors.put(field, text("validation.required"));
		}
		else if (v.length() > Terms.MAX_LENGTH) {
			errors.put(field, text("validation.maxLength", Terms.MAX_LENGTH));
		}
		return v;
	}

	private static String text(String value, String field, int max, Map<String, ApiException.Text> errors) {
		String v = blankToNull(value);
		if (v != null && v.length() > max) {
			errors.put(field, text("validation.maxLength", max));
		}
		return v;
	}

	private static ApiException.Text text(String key, Object... args) {
		return new ApiException.Text(key, args);
	}

	private static String blankToNull(String s) {
		return s == null || s.isBlank() ? null : s.trim();
	}

}
