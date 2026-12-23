package ch.paynesh.pos.business;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Supplier;

/**
 * In-memory state kept per business (change share-hosted-backend, design D6): caches, limits and waiting test prints
 * that used to be one per backend. {@link #get()} returns the state of the current business and creates it on first
 * use; on site there is only one. Entries of a removed or stopped business are dropped through
 * {@link PerBusinessState#drop(String)}.
 */
public final class PerBusiness<T> {

	private final CurrentBusiness current;

	private final Supplier<T> factory;

	private final Map<String, T> values = new ConcurrentHashMap<>();

	PerBusiness(CurrentBusiness current, Supplier<T> factory) {
		this.current = current;
		this.factory = factory;
	}

	/** State for a single business, for classes created outside Spring (tests). */
	public static <T> PerBusiness<T> single(Supplier<T> factory) {
		return new PerBusiness<>(CurrentBusiness.single(""), factory);
	}

	/** The state of the current business; throws {@link NoBusinessException} on a shared backend without one. */
	public T get() {
		return values.computeIfAbsent(current.code(), code -> factory.get());
	}

	/** Forgets the state of every business, e.g. after tests reset the database. */
	public void clear() {
		values.clear();
	}

	void drop(String code) {
		values.remove(code);
	}

}
