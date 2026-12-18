package ch.paynesh.pos.tenant;

import java.util.Collection;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Supplier;

/**
 * In-memory state that exists once per business (design D6): {@link #get()} returns the value of the current business,
 * created on first use. Values of a business are dropped when it is removed from a shared backend. Create instances
 * with {@link Tenants#scoped(Supplier)}.
 */
public final class TenantScoped<T> {

	private final Tenants tenants;

	private final Supplier<T> factory;

	private final Map<String, T> values = new ConcurrentHashMap<>();

	TenantScoped(Tenants tenants, Supplier<T> factory) {
		this.tenants = tenants;
		this.factory = factory;
	}

	/** The value of the current business; throws without one in shared mode. */
	public T get() {
		return values.computeIfAbsent(tenants.current().code(), code -> factory.get());
	}

	/** The values of all businesses that have one, e.g. to reset them in tests. */
	public Collection<T> all() {
		return values.values();
	}

	void drop(String code) {
		values.remove(code);
	}

}
