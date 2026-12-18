package ch.paynesh.pos.tenant;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;
import java.time.Instant;
import java.util.regex.Pattern;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;

import ch.paynesh.pos.support.SharedTenancyTest;

/** Loading and dropping businesses (design D5, task 2.3). */
@ExtendWith(OutputCaptureExtension.class)
class SharedLifecycleTest extends SharedTenancyTest {

	@Autowired
	TenantPools pools;

	@Test
	void eachBusinessIsMigratedAndGetsItsFirstAdmin() {
		for (String code : new String[] { BAEREN, SONNE }) {
			assertThat(in(code, () -> jdbc.sql("SELECT count(*) FROM flyway_schema_history WHERE success")
				.query(Integer.class)
				.single())).isGreaterThan(20);
		}
	}

	@Test
	void failingMigrationLeavesTheOtherBusinessesReady() throws Exception {
		var broken = lifecycle.find(BROKEN).orElseThrow();
		assertThat(broken.state()).isEqualTo(TenantLifecycle.State.FAILED);
		assertThat(broken.reason()).contains("staff");
		assertThat(pools.get(BROKEN)).isNull();
		assertThat(lifecycle.ready()).extracting(Tenant::code).contains(BAEREN, SONNE).doesNotContain(BROKEN);

		mvc.perform(as(BROKEN, get("/installation")))
			.andExpect(status().isServiceUnavailable())
			.andExpect(header().string("Retry-After", "10"));
		mvc.perform(as(BAEREN, get("/installation"))).andExpect(status().isOk());
	}

	@Test
	void addedBusinessIsLoadedWhileOthersKeepAnswering(CapturedOutput output) throws Exception {
		sql(jdbcUrl("tanne"), "DROP SCHEMA public CASCADE");
		sql(jdbcUrl("tanne"), "CREATE SCHEMA public");
		writeRegistry(BAEREN, SONNE, BROKEN, "tanne");

		registry.reload();
		mvc.perform(as(BAEREN, get("/installation"))).andExpect(status().isOk());
		lifecycle.awaitIdle(Duration.ofSeconds(60));

		assertThat(lifecycle.find("tanne").orElseThrow().state()).isEqualTo(TenantLifecycle.State.READY);
		var pin = Pattern.compile("Business: tanne  Username: admin  One-time PIN: (\\d{6})").matcher(output.getOut());
		assertThat(pin.find()).isTrue();
		login("tanne", "admin", pin.group(1));
	}

	@Test
	void removedBusinessIsNoLongerServedAndItsPoolAndStateAreGone() throws Exception {
		var pool = pools.get(BAEREN);
		Instant now = Instant.now();
		in(BAEREN, () -> {
			for (int i = 0; i < 20; i++) {
				loginAddressLimit.failed("203.0.113.1", now);
			}
			return null;
		});
		writeRegistry(SONNE, BROKEN);

		registry.reload();
		lifecycle.awaitIdle(Duration.ofSeconds(60));

		assertThat(lifecycle.find(BAEREN)).isEmpty();
		assertThat(pool.isClosed()).isTrue();
		mvc.perform(as(BAEREN, get("/installation"))).andExpect(status().isNotFound());
		mvc.perform(as(SONNE, get("/installation"))).andExpect(status().isOk());

		writeRegistry(BAEREN, SONNE, BROKEN);
		registry.reload();
		lifecycle.awaitIdle(Duration.ofSeconds(60));
		assertThat(in(BAEREN, () -> loginAddressLimit.blocked("203.0.113.1", now))).isFalse();
	}

	@Test
	void changedPasswordReloadsOnlyThatBusiness() throws Exception {
		var baerenPool = pools.get(BAEREN);
		var sonnePool = pools.get(SONNE);
		writeRegistryJson("{\"businesses\":[" + registryEntry(BAEREN, "wrong") + "," + registryEntry(SONNE, POSTGRES.getPassword())
				+ "," + registryEntry(BROKEN, POSTGRES.getPassword()) + "]}");

		registry.reload();
		lifecycle.awaitIdle(Duration.ofSeconds(60));

		assertThat(baerenPool.isClosed()).isTrue();
		assertThat(lifecycle.find(BAEREN).orElseThrow().state()).isEqualTo(TenantLifecycle.State.FAILED);
		assertThat(pools.get(SONNE)).isSameAs(sonnePool);
		mvc.perform(as(SONNE, get("/installation"))).andExpect(status().isOk());
	}

}
