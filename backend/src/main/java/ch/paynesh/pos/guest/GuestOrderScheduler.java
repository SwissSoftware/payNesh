package ch.paynesh.pos.guest;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;

import ch.paynesh.pos.business.CurrentBusiness;

/**
 * Runs {@link GuestOrderJobs}: reconciliation and expiry every minute, name removal daily. On a shared hosted backend
 * for each served business in turn (change share-hosted-backend, design D6).
 */
@Configuration
@EnableScheduling
@ConditionalOnProperty(name = "pos.guest.jobs-enabled", havingValue = "true", matchIfMissing = true)
class GuestOrderScheduler {

	private final GuestOrderJobs jobs;

	private final CurrentBusiness current;

	GuestOrderScheduler(GuestOrderJobs jobs, CurrentBusiness current) {
		this.jobs = jobs;
		this.current = current;
	}

	@Scheduled(fixedDelayString = "${pos.guest.job-interval:1m}", initialDelayString = "${pos.guest.job-interval:1m}")
	void everyMinute() {
		current.forEachServed(jobs::reconcileAndExpire);
	}

	@Scheduled(cron = "0 30 3 * * *")
	void daily() {
		current.forEachServed(jobs::removeOldGuestNames);
	}

}
