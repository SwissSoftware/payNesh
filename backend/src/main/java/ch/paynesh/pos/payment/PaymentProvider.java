package ch.paynesh.pos.payment;

import java.time.Duration;
import java.util.Set;

/**
 * An online payment provider (spec online-payment, "Provider is replaceable"; change self-ordering, design D3). Guest
 * ordering and order handling only use this interface. Implementations take the installation's credentials on every
 * call and never keep them.
 */
public interface PaymentProvider {

	/** The provider's key as stored in {@code installation_settings.payment_provider}, e.g. {@code payrexx}. */
	String key();

	/** Creates a payment for one order and returns where to send the guest. */
	ProviderSession create(Credentials credentials, PaymentRequest request);

	/** The authoritative status of a payment, asked from the provider (design D4). */
	ProviderPayment fetch(Credentials credentials, String providerRef);

	/** Throws {@link PaymentProviderException} if the provider rejects the credentials or cannot be reached. */
	void verifyCredentials(Credentials credentials);

	/** Instance name and API secret of the installation's merchant account. */
	record Credentials(String instance, String secret) {

		@Override
		public String toString() {
			return "Credentials[instance=" + instance + "]";
		}

	}

	/** Where the provider sends the guest back to. */
	record RedirectUrls(String success, String failed, String cancel) {
	}

	/**
	 * One payment for the order total in the installation's currency, valid for {@code validity}. {@code referenceId}
	 * identifies the order at the provider.
	 */
	record PaymentRequest(String referenceId, long amountRappen, String currency, Set<PaymentMethod> methods,
			Duration validity, RedirectUrls redirects, String purpose) {
	}

	/** A created payment: the provider's reference and the payment page. */
	record ProviderSession(String providerRef, String paymentUrl) {
	}

	/** The payment as the provider reports it; {@code amountRappen} is what was captured or requested. */
	record ProviderPayment(String providerRef, PaymentStatus status, long amountRappen, String currency) {
	}

	/** Payment methods offered to guests (spec online-payment, "Payment methods"). */
	enum PaymentMethod {

		CARD, TWINT;

		/** Card payment always; TWINT only while the currency is CHF. */
		public static Set<PaymentMethod> forCurrency(String currency) {
			return "CHF".equals(currency) ? Set.of(CARD, TWINT) : Set.of(CARD);
		}

	}

	/** Matches {@code payment.status}. */
	enum PaymentStatus {

		OPEN, CAPTURED, FAILED, CANCELLED, EXPIRED;

		public String dbValue() {
			return name().toLowerCase();
		}

		public static PaymentStatus fromDb(String value) {
			return valueOf(value.toUpperCase());
		}

	}

}
