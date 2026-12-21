package ch.paynesh.pos.support;

import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.atomic.AtomicLong;

import ch.paynesh.pos.payment.PaymentProviderException;
import ch.paynesh.pos.payment.PayrexxProvider;
import tools.jackson.databind.json.JsonMapper;

/**
 * Stands in for Payrexx in integration tests (change self-ordering): accepts the secret {@code good}, keeps created
 * payments in memory, and lets tests capture, cancel, or break them.
 */
public class FakePaymentProvider extends PayrexxProvider {

	public static final String GOOD_SECRET = "good";

	public final List<PaymentRequest> created = new CopyOnWriteArrayList<>();

	public final List<String> fetched = new CopyOnWriteArrayList<>();

	private final Map<String, ProviderPayment> payments = new ConcurrentHashMap<>();

	private final AtomicLong ids = new AtomicLong(1000);

	public volatile boolean unavailable;

	public FakePaymentProvider() {
		super("http://payrexx.invalid/", JsonMapper.builder().build());
	}

	/** Factory for {@code @TestBean}. */
	public static PayrexxProvider create() {
		return new FakePaymentProvider();
	}

	public void reset() {
		created.clear();
		fetched.clear();
		payments.clear();
		unavailable = false;
	}

	@Override
	public ProviderSession create(Credentials credentials, PaymentRequest request) {
		check(credentials);
		String ref = Long.toString(ids.incrementAndGet());
		created.add(request);
		payments.put(ref, new ProviderPayment(ref, PaymentStatus.OPEN, request.amountRappen(), request.currency()));
		return new ProviderSession(ref, "https://pay.example/?payment=" + ref);
	}

	@Override
	public ProviderPayment fetch(Credentials credentials, String providerRef) {
		check(credentials);
		fetched.add(providerRef);
		ProviderPayment p = payments.get(providerRef);
		if (p == null) {
			throw new PaymentProviderException("Unknown gateway " + providerRef, false);
		}
		return p;
	}

	@Override
	public void verifyCredentials(Credentials credentials) {
		check(credentials);
	}

	/** The guest paid the full amount. */
	public void capture(String ref) {
		ProviderPayment p = payments.get(ref);
		payments.put(ref, new ProviderPayment(ref, PaymentStatus.CAPTURED, p.amountRappen(), p.currency()));
	}

	/** The provider reports a captured payment of a different amount. */
	public void capture(String ref, long amountRappen) {
		ProviderPayment p = payments.get(ref);
		payments.put(ref, new ProviderPayment(ref, PaymentStatus.CAPTURED, amountRappen, p.currency()));
	}

	public void cancel(String ref) {
		ProviderPayment p = payments.get(ref);
		payments.put(ref, new ProviderPayment(ref, PaymentStatus.CANCELLED, p.amountRappen(), p.currency()));
	}

	public String lastRef() {
		return Long.toString(ids.get());
	}

	private void check(Credentials credentials) {
		if (unavailable) {
			throw new PaymentProviderException("Payrexx not reachable", false);
		}
		if (!GOOD_SECRET.equals(credentials.secret())) {
			throw new PaymentProviderException("The API secret is not correct", true);
		}
	}

}
