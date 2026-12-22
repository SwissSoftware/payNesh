package ch.paynesh.pos.payment;

import java.time.Clock;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.regex.Pattern;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import ch.paynesh.pos.common.ApiException;
import ch.paynesh.pos.payment.PaymentProvider.Credentials;
import ch.paynesh.pos.payment.PaymentSettingsRepository.PaymentSettings;

/**
 * Payment provider credentials of the installation (spec online-payment, "Payment provider settings"; design D3). The
 * API secret is write-only: it is stored, but only whether one is saved is ever returned.
 */
@Service
public class PaymentSettingsService {

	private static final Logger log = LoggerFactory.getLogger(PaymentSettingsService.class);

	/** Payrexx instance names are the subdomain of the merchant account. */
	private static final Pattern INSTANCE = Pattern.compile("[a-z0-9][a-z0-9-]{0,79}");

	private final PaymentSettingsRepository repository;

	private final Map<String, PaymentProvider> providers = new LinkedHashMap<>();

	private final Clock clock;

	public PaymentSettingsService(PaymentSettingsRepository repository, List<PaymentProvider> providers, Clock clock) {
		this.repository = repository;
		this.clock = clock;
		for (PaymentProvider p : providers) {
			this.providers.put(p.key(), p);
		}
	}

	/** The providers an admin can choose (spec online-payment, "Only Payrexx selectable"). */
	public List<String> providerKeys() {
		return List.copyOf(providers.keySet());
	}

	public PaymentSettings get() {
		return repository.get();
	}

	/** The configured provider with its credentials, or empty while none is saved. */
	public Optional<Configured> configured() {
		PaymentSettings s = repository.get();
		if (!s.configured() || !providers.containsKey(s.provider())) {
			return Optional.empty();
		}
		return Optional.of(new Configured(providers.get(s.provider()), new Credentials(s.instance(), s.secret())));
	}

	public record Configured(PaymentProvider provider, Credentials credentials) {
	}

	/**
	 * Saves provider and instance; a blank {@code secret} keeps the saved one, so admins can change the instance
	 * without entering the secret again.
	 */
	@Transactional
	public PaymentSettings save(String provider, String instance, String secret) {
		PaymentSettings current = repository.lockForUpdate();
		Map<String, ApiException.Text> errors = new LinkedHashMap<>();
		String p = provider == null ? null : provider.trim();
		if (p == null || !providers.containsKey(p)) {
			errors.put("provider", new ApiException.Text("validation.payment.provider"));
		}
		String i = instance == null ? "" : instance.trim().toLowerCase();
		if (!INSTANCE.matcher(i).matches()) {
			errors.put("instance", new ApiException.Text("validation.payment.instance"));
		}
		String s = secret == null || secret.isBlank() ? current.secret() : secret.trim();
		if (s == null) {
			errors.put("secret", new ApiException.Text("validation.payment.secretRequired"));
		}
		else if (s.length() > 200) {
			errors.put("secret", new ApiException.Text("validation.maxLength", 200));
		}
		if (!errors.isEmpty()) {
			throw ApiException.validation(errors);
		}
		repository.update(new PaymentSettings(p, i, s), clock.instant());
		return repository.get();
	}

	/** Asks the provider whether it accepts the saved credentials (spec online-payment, "Test credentials"). */
	public void test() {
		Configured c = configured().orElseThrow(() -> ApiException.conflict("error.payment.notConfigured"));
		try {
			c.provider().verifyCredentials(c.credentials());
		}
		catch (PaymentProviderException ex) {
			log.info("Payment provider test failed: {}", ex.getMessage());
			if (ex.credentialsRejected()) {
				throw ApiException.conflict("error.payment.credentialsRejected");
			}
			throw ApiException.of(HttpStatus.BAD_GATEWAY, "error.payment.providerUnavailable");
		}
	}

}
