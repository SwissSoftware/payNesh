package ch.paynesh.pos.printing;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;

import ch.paynesh.pos.tenant.Tenant;
import ch.paynesh.pos.tenant.TenantDirectory;
import ch.paynesh.pos.tenant.Tenants;

/**
 * Makes jobs unclear that a print bridge took and never reported (change add-escpos-printers, design D5). Runs on
 * hosted installations too, where bridges are the only way to print, for every business of a shared backend; one
 * business's failure does not stop the others (change shared-backend-for-hosted-businesses, design D6). Tests switch it
 * off and call {@link BridgeJobs#expireClaims()} directly.
 */
@Configuration
@EnableScheduling
@ConditionalOnProperty(name = "pos.printing.worker-enabled", havingValue = "true", matchIfMissing = true)
class BridgeScheduler {

	private static final Logger log = LoggerFactory.getLogger(BridgeScheduler.class);

	private final BridgeJobs jobs;

	private final TenantDirectory tenants;

	BridgeScheduler(BridgeJobs jobs, TenantDirectory tenants) {
		this.jobs = jobs;
		this.tenants = tenants;
	}

	@Scheduled(fixedDelayString = "${pos.printing.poll-interval:1s}")
	void tick() {
		for (Tenant tenant : tenants.ready()) {
			try {
				Tenants.run(tenant, jobs::expireClaims);
			}
			catch (RuntimeException ex) {
				log.error("Expiring print bridge claims of business {} failed", tenant.code(), ex);
			}
		}
	}

}
