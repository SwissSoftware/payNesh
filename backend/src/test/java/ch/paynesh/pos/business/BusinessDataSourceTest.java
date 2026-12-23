package ch.paynesh.pos.business;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;

import org.awaitility.Awaitility;
import org.junit.jupiter.api.Test;

import ch.paynesh.pos.support.MultiBusinessTest;

/** Routing data source with one pool per business (change share-hosted-backend, design D4; task 2.1). */
class BusinessDataSourceTest extends MultiBusinessTest {

	@Test
	void queriesGoToTheDatabaseOfTheBusiness() {
		assertThat(in(BAEREN, () -> jdbc.sql("SELECT current_database()").query(String.class).single()))
			.isEqualTo("pos_baeren");
		assertThat(in(SONNE, () -> jdbc.sql("SELECT current_user").query(String.class).single()))
			.isEqualTo("pos_sonne");

		inBusiness(BAEREN, () -> jdbc.sql("INSERT INTO category (name, display_order) VALUES ('Bier', 0)").update());

		assertThat(in(BAEREN, () -> jdbc.sql("SELECT count(*) FROM category").query(Long.class).single())).isOne();
		assertThat(in(SONNE, () -> jdbc.sql("SELECT count(*) FROM category").query(Long.class).single())).isZero();
	}

	@Test
	void withoutABusinessNothingIsQueried() {
		assertThatThrownBy(() -> jdbc.sql("SELECT 1").query(Integer.class).single())
			.hasRootCauseInstanceOf(NoBusinessException.class);
		assertThatThrownBy(() -> settingsService.get()).hasRootCauseInstanceOf(NoBusinessException.class);
	}

	@Test
	void stoppedDatabaseMakesOnlyItsBusinessUnavailableUntilItIsBack() throws Exception {
		acceptConnections(SONNE, false);
		try {
			// The first request waits for the pool's connection timeout, the next ones are answered at once.
			mvc.perform(get("/installation").with(at(SONNE)))
				.andExpect(status().isServiceUnavailable())
				.andExpect(content().string(BusinessProblems.NOT_AVAILABLE_BODY));
			mvc.perform(get("/health").with(at(SONNE))).andExpect(status().isServiceUnavailable());
			mvc.perform(get("/installation").with(at(BAEREN))).andExpect(status().isOk());
		}
		finally {
			acceptConnections(SONNE, true);
		}

		// No operator action: a request after the retry interval uses the database again.
		Awaitility.await().atMost(Duration.ofSeconds(30)).pollInterval(Duration.ofMillis(500)).untilAsserted(
				() -> mvc.perform(get("/installation").with(at(SONNE))).andExpect(status().isOk()));
		assertThat(registry.served()).containsExactly(BAEREN, SONNE);
	}

}
