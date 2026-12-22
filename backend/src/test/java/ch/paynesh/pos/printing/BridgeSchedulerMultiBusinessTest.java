package ch.paynesh.pos.printing;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.sql.Timestamp;
import java.time.Duration;
import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;

import ch.paynesh.pos.business.CurrentBusiness;
import ch.paynesh.pos.menu.MenuRepository;
import ch.paynesh.pos.support.MultiBusinessTest;

/**
 * Bridge claim expiry on a shared backend (change share-hosted-backend, design D6; task 3.4): one loop over the served
 * businesses, each with its own context, and a failing business does not stop the others.
 */
class BridgeSchedulerMultiBusinessTest extends MultiBusinessTest {

	@Autowired
	BridgeJobs bridgeJobs;

	@Autowired
	CurrentBusiness current;

	@Autowired
	MenuRepository menu;

	@Autowired
	PrinterRepository printers;

	/** A USB printer for a new category, an order sent to it, and its job taken by the bridge two minutes ago. */
	private long claimedJob(String code) throws Exception {
		long item = in(code, () -> {
			long category = menu.insertCategory("Food");
			long printer = printers.insert(new PrinterRepository.Fields("Kitchen", null, "", true, false, true,
					Printer.Connection.USB, null, Printer.PaperWidth.MM80, new Printer.UsbIdentity(14076, 32770, "K")));
			printers.setCategories(printer, List.of(category));
			return menu.insertItem(category, "Rösti", 2200, null, true, null, 81);
		});
		mvc.perform(post("/orders").with(at(code))
			.with(bearer(waiterToken(code)))
			.contentType(MediaType.APPLICATION_JSON)
			.content("{\"tableLabel\":\"1\",\"lines\":[{\"menuItemId\":" + item + ",\"qty\":1}]}"))
			.andExpect(status().isCreated());
		return in(code, () -> {
			long job = jdbc.sql("SELECT id FROM print_job").query(Long.class).single();
			jdbc.sql("UPDATE print_job SET status = 'printing', claimed_at = ? WHERE id = ?")
				.params(Timestamp.from(clock.instant().minus(Duration.ofMinutes(2))), job)
				.update();
			return job;
		});
	}

	private String jobStatus(String code, long job) {
		return in(code, () -> jdbc.sql("SELECT status FROM print_job WHERE id = ?").param(job).query(String.class).single());
	}

	@Test
	void expiredClaimsOfEveryBusinessBecomeUnclearAndAFailureDoesNotStopTheLoop() throws Exception {
		long baerenJob = claimedJob(BAEREN);
		long sonneJob = claimedJob(SONNE);
		var scheduler = new BridgeScheduler(bridgeJobs, current);

		// baeren comes first in the loop and fails.
		superuser("pos_baeren", "ALTER TABLE print_job RENAME TO print_job_broken");
		try {
			scheduler.tick();
			assertThat(jobStatus(SONNE, sonneJob)).isEqualTo("unclear");
		}
		finally {
			superuser("pos_baeren", "ALTER TABLE print_job_broken RENAME TO print_job");
		}

		scheduler.tick();
		assertThat(jobStatus(BAEREN, baerenJob)).isEqualTo("unclear");
	}

}
