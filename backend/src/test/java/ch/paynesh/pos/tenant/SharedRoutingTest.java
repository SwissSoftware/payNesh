package ch.paynesh.pos.tenant;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import ch.paynesh.pos.support.SharedTenancyTest;

/** The routing DataSource of the shared backend (design D3, task 2.2). */
class SharedRoutingTest extends SharedTenancyTest {

	@Autowired
	TenantPools pools;

	@Test
	void queryWithoutABusinessFails() {
		assertThatThrownBy(() -> jdbc.sql("SELECT 1").query(Integer.class).single())
			.hasStackTraceContaining("no business for this request");
	}

	@Test
	void queryGoesToTheDatabaseOfTheBoundBusiness() {
		assertThat(in(BAEREN, () -> jdbc.sql("SELECT current_database()").query(String.class).single()))
			.isEqualTo(BAEREN);
		assertThat(in(SONNE, () -> jdbc.sql("SELECT current_database()").query(String.class).single()))
			.isEqualTo(SONNE);
	}

	@Test
	void businessWithoutPoolHasNoDatabase() {
		assertThatThrownBy(() -> in(BROKEN, () -> jdbc.sql("SELECT 1").query(Integer.class).single()))
			.hasStackTraceContaining("business broken has no database connection");
	}

	@Test
	void poolsAreSmallAndHoldNoIdleConnections() {
		var pool = pools.get(BAEREN);
		assertThat(pool.getMaximumPoolSize()).isEqualTo(4);
		assertThat(pool.getMinimumIdle()).isZero();
		assertThat(pool.getIdleTimeout()).isEqualTo(120_000);
	}

}
