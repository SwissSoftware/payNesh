package ch.paynesh.pos.tenant;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;

import ch.paynesh.pos.support.SharedTenancyTest;

/** Spec hosted-installations, "Health per business" (task 2.5). */
class SharedHealthTest extends SharedTenancyTest {

	@Test
	void businessWhoseDatabaseIsDownIsUnhealthyWhileTheOthersAreUp() throws Exception {
		sql(POSTGRES.getJdbcUrl(), "ALTER DATABASE sonne ALLOW_CONNECTIONS false");
		sql(POSTGRES.getJdbcUrl(), "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = 'sonne'");
		try {
			mvc.perform(as(SONNE, get("/health")))
				.andExpect(status().isServiceUnavailable())
				.andExpect(jsonPath("$.status").value("DOWN"));
			mvc.perform(as(BAEREN, get("/health"))).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("UP"));
			mvc.perform(get("/health")).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("UP"));
		}
		finally {
			sql(POSTGRES.getJdbcUrl(), "ALTER DATABASE sonne ALLOW_CONNECTIONS true");
		}
		mvc.perform(as(SONNE, get("/health"))).andExpect(status().isOk());
	}

	@Test
	void businessThatFailedToLoadIsUnhealthy() throws Exception {
		mvc.perform(as(BROKEN, get("/health"))).andExpect(status().isServiceUnavailable());
	}

}
