package ch.paynesh.pos.business;

import static org.hamcrest.Matchers.containsInAnyOrder;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

import ch.paynesh.pos.support.MultiBusinessTest;

/**
 * The business of a request (change share-hosted-backend, design D2, D3; tasks 1.2, 1.3): the X-Pos-Business header
 * that Caddy sets, the "not available" answer, and the management endpoints.
 */
class BusinessRequestTest extends MultiBusinessTest {

	@Test
	void runningBusinessIsServed() throws Exception {
		mvc.perform(get("/installation").with(at(BAEREN)))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.businessName").value(BAEREN));
		mvc.perform(get("/health").with(at(SONNE))).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("UP"));
	}

	@Test
	void requestWithoutBusinessIsNotAvailable() throws Exception {
		mvc.perform(get("/installation"))
			.andExpect(status().isServiceUnavailable())
			.andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_PROBLEM_JSON))
			.andExpect(content().string(BusinessProblems.NOT_AVAILABLE_BODY));
		mvc.perform(post("/auth/login").contentType(MediaType.APPLICATION_JSON).content(json("username", "boss", "pin", "1111")))
			.andExpect(status().isServiceUnavailable());
	}

	/** The container's health check asks without a business; it only learns that the process runs. */
	@Test
	void healthWithoutBusinessIsTheLivenessOfTheProcess() throws Exception {
		mvc.perform(get("/health")).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("UP"));
	}

	@Test
	void unknownBusinessIsNotAvailable() throws Exception {
		mvc.perform(get("/installation").with(at("linde")))
			.andExpect(status().isServiceUnavailable())
			.andExpect(content().string(BusinessProblems.NOT_AVAILABLE_BODY));
		mvc.perform(get("/health").with(at("../baeren"))).andExpect(status().isServiceUnavailable());
	}

	@Test
	void suspendedBusinessIsNotAvailableAndTheOthersRun() throws Exception {
		writeTenant(SONNE, "suspended", "");
		reloadAndWait();

		mvc.perform(get("/installation").with(at(SONNE)))
			.andExpect(status().isServiceUnavailable())
			.andExpect(content().string(BusinessProblems.NOT_AVAILABLE_BODY));
		mvc.perform(get("/health").with(at(SONNE))).andExpect(status().isServiceUnavailable());
		mvc.perform(get("/installation").with(at(BAEREN))).andExpect(status().isOk());

		writeTenant(SONNE, "active", "");
		reloadAndWait();
		mvc.perform(get("/installation").with(at(SONNE))).andExpect(status().isOk());
	}

	@Test
	void managementEndpointsAreOnlyOnTheManagementPort() throws Exception {
		mvc.perform(get("/internal/businesses")).andExpect(status().isNotFound());
		mvc.perform(get("/internal/businesses").with(at(BAEREN))).andExpect(status().isNotFound());
		mvc.perform(post("/internal/businesses/reload").with(at(BAEREN))).andExpect(status().isNotFound());

		mvc.perform(get("/internal/businesses").with(managementPort()))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$[*].code", containsInAnyOrder(BAEREN, SONNE)))
			.andExpect(jsonPath("$[0].state").value("active"))
			.andExpect(jsonPath("$[0].served").value(true))
			.andExpect(jsonPath("$[0].migration").value("done"));
		mvc.perform(post("/internal/businesses/reload").with(managementPort())).andExpect(status().isOk());
		mvc.perform(get("/internal/businesses.txt").with(managementPort()))
			.andExpect(status().isOk())
			.andExpect(content().string(org.hamcrest.Matchers.containsString("baeren\tactive\tyes\tdone\t")))
			.andExpect(content().string(org.hamcrest.Matchers.containsString("sonne\tactive\tyes\tdone\t")));
		mvc.perform(get("/internal/businesses.txt").with(at(BAEREN))).andExpect(status().isNotFound());
	}

	@Test
	void nothingElseIsServedOnTheManagementPort() throws Exception {
		mvc.perform(get("/installation").with(managementPort()).with(at(BAEREN))).andExpect(status().isNotFound());
		mvc.perform(get("/health").with(managementPort())).andExpect(status().isNotFound());
	}

	@Test
	void reloadPicksUpStateChanges() throws Exception {
		writeTenant(SONNE, "restoring", "");

		mvc.perform(post("/internal/businesses/reload").with(managementPort()))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$[?(@.code == 'sonne')].state").value("restoring"))
			.andExpect(jsonPath("$[?(@.code == 'sonne')].served").value(false));
		mvc.perform(get("/installation").with(at(SONNE))).andExpect(status().isServiceUnavailable());
	}

}
