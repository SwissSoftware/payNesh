package ch.paynesh.pos.business;

import java.util.Arrays;

/**
 * {@code POS_TENANT_STATE} of a business in {@code tenants/<code>.env} (change share-hosted-backend, design D3). A
 * business runs while it is {@code active} or {@code creating}, as {@code runs()} in tenant.sh. {@code restoring} and
 * {@code updating} only make the backend stop serving it. A value the backend does not know counts as not running.
 */
public enum BusinessState {

	ACTIVE("active", true), CREATING("creating", true), SUSPENDED("suspended", false),
	TRIAL_ENDED("trial-ended", false), RESTORING("restoring", false), UPDATING("updating", false),
	UNKNOWN("unknown", false);

	private final String value;

	private final boolean running;

	BusinessState(String value, boolean running) {
		this.value = value;
		this.running = running;
	}

	public String value() {
		return value;
	}

	public boolean running() {
		return running;
	}

	static BusinessState of(String value) {
		return Arrays.stream(values()).filter(s -> s.value.equals(value)).findFirst().orElse(UNKNOWN);
	}

}
