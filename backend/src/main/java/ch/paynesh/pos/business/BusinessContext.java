package ch.paynesh.pos.business;

import java.util.Optional;
import java.util.function.Supplier;

import org.slf4j.MDC;

/**
 * The business a request or a background job works for (change share-hosted-backend, design D2). Bound with a
 * {@link ScopedValue}, so it cannot leak to the next request on a pooled thread. Only {@link CurrentBusiness} and the
 * code that binds it use this class directly.
 */
public record BusinessContext(String code) {

	/** MDC key of the business code; the log pattern shows it (design D6). */
	public static final String MDC_KEY = "business";

	private static final ScopedValue<BusinessContext> CURRENT = ScopedValue.newInstance();

	/** The bound business, if any. */
	static Optional<BusinessContext> bound() {
		return CURRENT.isBound() ? Optional.of(CURRENT.get()) : Optional.empty();
	}

	/** Runs {@code op} for business {@code code}, with the code in the MDC. */
	public static <R, X extends Throwable> R call(String code, ScopedValue.CallableOp<R, X> op) throws X {
		String previous = MDC.get(MDC_KEY);
		MDC.put(MDC_KEY, code);
		try {
			return ScopedValue.where(CURRENT, new BusinessContext(code)).call(op);
		}
		finally {
			if (previous == null) {
				MDC.remove(MDC_KEY);
			}
			else {
				MDC.put(MDC_KEY, previous);
			}
		}
	}

	/** Runs {@code job} for business {@code code}, with the code in the MDC. */
	public static void run(String code, Runnable job) {
		call(code, () -> {
			job.run();
			return null;
		});
	}

	/** Returns the value of {@code supplier} computed for business {@code code}. */
	public static <T> T get(String code, Supplier<T> supplier) {
		return call(code, supplier::get);
	}

}
