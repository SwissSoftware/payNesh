package ch.paynesh.pos.tenant;

import static ch.paynesh.pos.tenant.TenantTesting.tenant;
import static org.assertj.core.api.Assertions.assertThat;

import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.core.task.TaskDecorator;
import org.springframework.scheduling.concurrent.ThreadPoolTaskExecutor;

import ch.paynesh.pos.support.IntegrationTest;

/** The business travels with work handed to other threads and appears in log lines (design D6, task 1.5). */
@ExtendWith(OutputCaptureExtension.class)
class TenantHandOffTest extends IntegrationTest {

	@Autowired
	TaskDecorator tenantTaskDecorator;

	@Test
	void wrappedTaskSeesTheBusinessOfTheSubmitter() throws Exception {
		var tenants = Tenants.shared();
		try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
			Future<Tenant> seen = Tenants.call(tenant("baeren"),
					() -> executor.submit(Tenants.wrap(tenants::current)));

			assertThat(seen.get(5, TimeUnit.SECONDS).code()).isEqualTo("baeren");
		}
	}

	@Test
	void springExecutorWithTheTaskDecoratorCarriesTheBusiness() throws Exception {
		var executor = new ThreadPoolTaskExecutor();
		executor.setTaskDecorator(tenantTaskDecorator);
		executor.initialize();
		try {
			var tenants = Tenants.shared();
			var seen = new java.util.concurrent.CompletableFuture<String>();
			Tenants.run(tenant("sonne"), () -> executor.execute(() -> seen.complete(tenants.current().code())));

			assertThat(seen.get(5, TimeUnit.SECONDS)).isEqualTo("sonne");
		}
		finally {
			executor.shutdown();
		}
	}

	@Test
	void unwrappedTaskInSharedModeHasNoBusiness() throws Exception {
		var tenants = Tenants.shared();
		try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
			Future<Tenant> seen = Tenants.call(tenant("baeren"), () -> executor.submit(tenants::currentOrNull));

			assertThat(seen.get(5, TimeUnit.SECONDS)).isNull();
		}
	}

	@Test
	void logLinesNameTheBusiness(CapturedOutput output) {
		Tenants.run(tenant("baeren"), () -> LoggerFactory.getLogger(TenantHandOffTest.class).info("hello from a job"));

		assertThat(output.getOut()).containsPattern("business=baeren .*hello from a job");
	}

	@Test
	void bindingIsRestoredAfterwards() {
		var tenants = Tenants.shared();
		var before = tenants.currentOrNull();
		Tenants.run(tenant("baeren"), () -> {
			Tenants.run(tenant("sonne"), () -> assertThat(tenants.current().code()).isEqualTo("sonne"));
			assertThat(tenants.current().code()).isEqualTo("baeren");
		});
		assertThat(tenants.currentOrNull()).isEqualTo(before);
	}

}
