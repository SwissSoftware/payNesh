package ch.paynesh.pos.printing;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;
import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.runner.ApplicationContextRunner;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;

import ch.paynesh.pos.support.SharedTenancyTest;
import ch.paynesh.pos.tenant.TenancyConfiguration;
import ch.paynesh.pos.tenant.Tenants;

/** Background jobs of the shared backend run for every business (design D6, task 2.7). */
class SharedBridgeSchedulerTest extends SharedTenancyTest {

	@Autowired
	BridgeJobs bridgeJobs;

	@Autowired
	PrintJobRepository printJobs;

	@Autowired
	Tenants tenantsBean;

	/** Sends an order to a USB printer whose bridge takes the job and never reports; returns the order id. */
	private long claimedJob(String code) throws Exception {
		String admin = admin(code);
		String waiter = waiter(code);
		long[] pizza = item(code, "Pizza", "Margherita");
		String token = (String) usbPrinter(code, admin, "Counter", pizza[0])[1];
		long order = sendOrder(code, waiter, pizza[1]);
		mvc.perform(as(code, post("/bridge/poll")).header(HttpHeaders.AUTHORIZATION, "Bridge " + token)
			.contentType(MediaType.APPLICATION_JSON)
			.content("{\"status\":\"ready\"}")).andExpect(status().isOk());
		assertThat(jobStatus(code, order)).isEqualTo(PrintJob.Status.PRINTING);
		return order;
	}

	private PrintJob.Status jobStatus(String code, long order) {
		return in(code, () -> printJobs.findByOrder(order).get(0).status());
	}

	@Test
	void claimsExpireInEveryBusiness() throws Exception {
		long atBaeren = claimedJob(BAEREN);
		long atSonne = claimedJob(SONNE);
		clock.advance(Duration.ofSeconds(61));

		new BridgeScheduler(bridgeJobs, lifecycle).tick();

		assertThat(jobStatus(BAEREN, atBaeren)).isEqualTo(PrintJob.Status.UNCLEAR);
		assertThat(jobStatus(SONNE, atSonne)).isEqualTo(PrintJob.Status.UNCLEAR);
	}

	@Test
	void failureInOneBusinessDoesNotStopTheOthers() {
		List<String> seen = new ArrayList<>();
		var jobs = new BridgeJobs(null, null, null, null, null) {

			@Override
			public void expireClaims() {
				String code = tenantsBean.current().code();
				seen.add(code);
				if (code.equals(BAEREN)) {
					throw new IllegalStateException("database of baeren is gone");
				}
			}

		};

		new BridgeScheduler(jobs, () -> List.of(tenant(BAEREN), tenant(SONNE))).tick();

		assertThat(seen).containsExactly(BAEREN, SONNE);
	}

	@Test
	void sharedBackendDoesNotStartWithDirectPrinting() {
		new ApplicationContextRunner().withUserConfiguration(TenancyConfiguration.class)
			.withPropertyValues("pos.tenancy=shared", "pos.printing.direct=true", "pos.image-dir=target/x",
					"pos.tenants-file=target/x.json")
			.run(context -> assertThat(context).hasFailed()
				.getFailure()
				.hasStackTraceContaining("pos.tenancy=shared needs pos.printing.direct=false"));
	}

}
