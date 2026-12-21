package ch.paynesh.pos.guest;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;

/** Runs {@link GuestOrderJobs}: reconciliation and expiry every minute, name removal daily. */
@Configuration
@EnableScheduling
@ConditionalOnProperty(name = "pos.guest.jobs-enabled", havingValue = "true", matchIfMissing = true)
class GuestOrderScheduler {

	private final GuestOrderJobs jobs;

	GuestOrderScheduler(GuestOrderJobs jobs) {
		this.jobs = jobs;
	}

	@Scheduled(fixedDelayString = "${pos.guest.job-interval:1m}", initialDelayString = "${pos.guest.job-interval:1m}")
	void everyMinute() {
		jobs.reconcileAndExpire();
	}

	@Scheduled(cron = "0 30 3 * * *")
	void daily() {
		jobs.removeOldGuestNames();
	}

}
