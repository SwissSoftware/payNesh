package ch.paynesh.pos.payment;

/** The provider rejected the credentials or the request, or could not be reached. */
public class PaymentProviderException extends RuntimeException {

	private final boolean credentialsRejected;

	public PaymentProviderException(String message, boolean credentialsRejected, Throwable cause) {
		super(message, cause);
		this.credentialsRejected = credentialsRejected;
	}

	public PaymentProviderException(String message, boolean credentialsRejected) {
		this(message, credentialsRejected, null);
	}

	/** True if the provider answered that the instance or the API secret is wrong. */
	public boolean credentialsRejected() {
		return credentialsRejected;
	}

}
