package ch.paynesh.pos.auth;

import static ch.paynesh.pos.tenant.TenantTesting.tenant;
import static org.assertj.core.api.Assertions.assertThat;

import java.time.Instant;

import org.junit.jupiter.api.Test;

import ch.paynesh.pos.tenant.Tenant;
import ch.paynesh.pos.tenant.Tenants;

/** Spec hosted-installations, "Login limits per business" (change shared-backend-for-hosted-businesses, task 1.3). */
class LoginAddressLimitPerBusinessTest {

	private static final String ADDRESS = "203.0.113.7";

	private final Tenants tenants = Tenants.shared();

	private final LoginAddressLimit limit = new LoginAddressLimit(tenants);

	private final Tenant baeren = tenant("baeren");

	private final Tenant sonne = tenant("sonne");

	@Test
	void anAddressBlockedAtOneBusinessCanStillLogInAtAnother() {
		Instant now = Instant.parse("2026-12-18T10:00:00Z");
		Tenants.run(baeren, () -> {
			for (int i = 0; i < LoginAddressLimit.MAX_FAILURES; i++) {
				limit.failed(ADDRESS, now);
			}
		});

		assertThat(Tenants.call(baeren, () -> limit.blocked(ADDRESS, now))).isTrue();
		assertThat(Tenants.call(sonne, () -> limit.blocked(ADDRESS, now))).isFalse();
	}

	@Test
	void droppingABusinessForgetsOnlyItsCounters() {
		Instant now = Instant.parse("2026-12-18T10:00:00Z");
		for (Tenant t : new Tenant[] { baeren, sonne }) {
			Tenants.run(t, () -> {
				for (int i = 0; i < LoginAddressLimit.MAX_FAILURES; i++) {
					limit.failed(ADDRESS, now);
				}
			});
		}

		tenants.drop("baeren");

		assertThat(Tenants.call(baeren, () -> limit.blocked(ADDRESS, now))).isFalse();
		assertThat(Tenants.call(sonne, () -> limit.blocked(ADDRESS, now))).isTrue();
	}

}
