package ch.paynesh.pos.business;

import java.util.function.Consumer;

import org.springframework.beans.factory.ObjectProvider;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

/**
 * The code of the business being served (change share-hosted-backend, design D2, D6).
 * <p>
 * In single-business mode (on site and in tests: no {@code pos.tenants-dir}), the configured {@code pos.business-code}
 * is the fixed context, so every existing code path keeps working. On a shared hosted backend the code comes from the
 * request or job context, and code that needs it without one fails with {@link NoBusinessException}.
 */
@Component
public class CurrentBusiness {

	private final String configuredCode;

	private final boolean multiBusiness;

	private final ObjectProvider<BusinessDirectory> directory;

	@Autowired
	public CurrentBusiness(@Value("${pos.business-code:}") String configuredCode,
			@Value("${pos.tenants-dir:}") String tenantsDir, ObjectProvider<BusinessDirectory> directory) {
		this.configuredCode = configuredCode == null ? "" : configuredCode.trim();
		this.multiBusiness = MultiBusinessCondition.enabled(tenantsDir);
		this.directory = directory;
	}

	/** A single-business context with the given code, for code and tests outside Spring. */
	public static CurrentBusiness single(String code) {
		return new CurrentBusiness(code, "", null);
	}

	/** Whether one backend serves several businesses. */
	public boolean multiBusiness() {
		return multiBusiness;
	}

	/** Whether a business is bound; on site always. */
	public boolean hasBusiness() {
		return !multiBusiness || BusinessContext.bound().isPresent();
	}

	/** The code of the current business; on site the configured one, which may be empty. */
	public String code() {
		return BusinessContext.bound().map(BusinessContext::code).orElseGet(() -> {
			if (multiBusiness) {
				throw new NoBusinessException();
			}
			return configuredCode;
		});
	}

	/**
	 * Runs {@code job} once for every business this backend serves, each with its own context: in single-business mode
	 * once, as before. A failing business does not stop the others (design D6).
	 */
	public void forEachServed(Runnable job) {
		if (!multiBusiness) {
			job.run();
			return;
		}
		directory.getObject().forEachServed(code -> BusinessContext.run(code, job));
	}

	/**
	 * The database of the current business ended or lost a connection in use; on a shared backend its other pooled
	 * connections are dropped too, so the next request connects afresh (design D4). Nothing on site.
	 */
	public void connectionLost() {
		if (multiBusiness) {
			BusinessContext.bound().ifPresent(c -> directory.getObject().connectionLost(c.code()));
		}
	}

	/** The businesses a shared backend serves; see {@link CurrentBusiness#forEachServed}. */
	public interface BusinessDirectory {

		/** Calls {@code action} with the code of every served business; logs and skips failures. */
		void forEachServed(Consumer<String> action);

		/** See {@link CurrentBusiness#connectionLost()}. */
		void connectionLost(String code);

	}

}
