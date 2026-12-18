package ch.paynesh.pos.tenant;

import java.util.List;
import java.util.Optional;
import java.util.concurrent.Callable;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.function.Supplier;

import org.slf4j.MDC;

/**
 * The business of the current request or job (change shared-backend-for-hosted-businesses, design D3). Components ask
 * {@link #current()} instead of reading {@code pos.business-code}, {@code pos.image-dir}, or {@code pos.initial-language}.
 *
 * <p>
 * A business is bound to the thread by {@link #bind(Tenant)} — by {@link TenantFilter} per request, and by schedulers
 * and the tenant lifecycle per job. In single mode the one implicit business is the fallback, so code that runs outside
 * a request (tests, start-up) keeps working. In shared mode there is no fallback: without a bound business
 * {@link #current()} throws, and so does every database access (fail closed).
 *
 * <p>
 * Work handed to another thread must carry the business along: wrap it with {@link #wrap(Runnable)} or use the
 * {@code TaskDecorator} of {@link TenancyConfiguration}.
 */
public final class Tenants {

	/** Logging MDC key of the business code (design D6). */
	public static final String MDC_KEY = "business";

	private static final ThreadLocal<Tenant> BOUND = new ThreadLocal<>();

	private final Tenant implicit;

	private final List<TenantScoped<?>> scopes = new CopyOnWriteArrayList<>();

	private Tenants(Tenant implicit) {
		this.implicit = implicit;
	}

	/** Single mode: {@code tenant} is the business of everything that has no other business bound. */
	public static Tenants single(Tenant tenant) {
		return new Tenants(java.util.Objects.requireNonNull(tenant));
	}

	/** Shared mode: no business unless one is bound. */
	public static Tenants shared() {
		return new Tenants(null);
	}

	public boolean isShared() {
		return implicit == null;
	}

	/** The implicit business of single mode; empty in shared mode. */
	public Optional<Tenant> implicit() {
		return Optional.ofNullable(implicit);
	}

	/**
	 * The business of this request or job.
	 *
	 * @throws IllegalStateException in shared mode when no business is bound
	 */
	public Tenant current() {
		Tenant tenant = currentOrNull();
		if (tenant == null) {
			throw new IllegalStateException("no business for this request");
		}
		return tenant;
	}

	/** The business of this request or job, or null in shared mode when none is bound. */
	public Tenant currentOrNull() {
		Tenant bound = BOUND.get();
		return bound != null ? bound : implicit;
	}

	/** Per-business state whose values come from {@code factory} (design D6). */
	public <T> TenantScoped<T> scoped(Supplier<T> factory) {
		var scoped = new TenantScoped<>(this, factory);
		scopes.add(scoped);
		return scoped;
	}

	/** Forgets all per-business state of {@code code}; after a business was removed. */
	public void drop(String code) {
		scopes.forEach(scope -> scope.drop(code));
	}

	/**
	 * Binds {@code tenant} to this thread until the returned binding is closed; the previous binding is restored then.
	 * Puts the business code into the logging MDC.
	 */
	public static Binding bind(Tenant tenant) {
		java.util.Objects.requireNonNull(tenant, "tenant");
		Tenant previous = BOUND.get();
		String previousMdc = MDC.get(MDC_KEY);
		BOUND.set(tenant);
		putMdc(tenant.code());
		return () -> {
			if (previous == null) {
				BOUND.remove();
			}
			else {
				BOUND.set(previous);
			}
			putMdc(previousMdc);
		};
	}

	/** Runs {@code task} with {@code tenant} bound. */
	public static void run(Tenant tenant, Runnable task) {
		try (Binding ignored = bind(tenant)) {
			task.run();
		}
	}

	/** Returns {@code task}'s result, computed with {@code tenant} bound. */
	public static <T> T call(Tenant tenant, Supplier<T> task) {
		try (Binding ignored = bind(tenant)) {
			return task.get();
		}
	}

	/**
	 * {@code task} for another thread, run with the business that is bound now (or none, if none is bound; the
	 * implicit business of single mode still applies there).
	 */
	public static Runnable wrap(Runnable task) {
		Tenant tenant = BOUND.get();
		if (tenant == null) {
			return task;
		}
		return () -> run(tenant, task);
	}

	/** Like {@link #wrap(Runnable)}, for a task with a result. */
	public static <T> Callable<T> wrap(Callable<T> task) {
		Tenant tenant = BOUND.get();
		if (tenant == null) {
			return task;
		}
		return () -> {
			try (Binding ignored = bind(tenant)) {
				return task.call();
			}
		};
	}

	private static void putMdc(String code) {
		if (code == null || code.isEmpty()) {
			MDC.remove(MDC_KEY);
		}
		else {
			MDC.put(MDC_KEY, code);
		}
	}

	/** A business bound to the thread; closing it restores the previous one. */
	@FunctionalInterface
	public interface Binding extends AutoCloseable {

		@Override
		void close();

	}

}
