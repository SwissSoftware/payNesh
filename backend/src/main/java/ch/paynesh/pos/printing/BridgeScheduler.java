package ch.paynesh.pos.printing;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;

import ch.paynesh.pos.business.CurrentBusiness;

/**
 * Makes jobs unclear that a print bridge took and never reported (change add-escpos-printers, design D5). Runs on
 * hosted installations too, where bridges are the only way to print. On a shared hosted backend it runs for each
 * served business in turn, every 10 s instead of every second (change share-hosted-backend, design D6); with a claim
 * timeout of 60 s that delays an unclear job by at most 10 s. Tests switch it off and call
 * {@link BridgeJobs#expireClaims()} directly.
 */
@Configuration
@EnableScheduling
@ConditionalOnProperty(name = "pos.printing.worker-enabled", havingValue = "true", matchIfMissing = true)
class BridgeScheduler {

	private final BridgeJobs jobs;

	private final CurrentBusiness current;

	BridgeScheduler(BridgeJobs jobs, CurrentBusiness current) {
		this.jobs = jobs;
		this.current = current;
	}

	@Scheduled(fixedDelayString = "${pos.printing.bridge-expiry-interval:${pos.printing.poll-interval:1s}}")
	void tick() {
		current.forEachServed(jobs::expireClaims);
	}

}
