package ch.paynesh.pos.tenant;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.options;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpHeaders;

import ch.paynesh.pos.support.SharedTenancyTest;

/** The browser origin of a business in a shared backend (design D6, task 2.6). */
class SharedCorsTest extends SharedTenancyTest {

	private static final String BAEREN_ORIGIN = "https://baeren.paynesh.test";

	@Test
	void originOfTheBusinessIsAllowed() throws Exception {
		mvc.perform(as(BAEREN, options("/orders")).header(HttpHeaders.ORIGIN, BAEREN_ORIGIN)
			.header(HttpHeaders.ACCESS_CONTROL_REQUEST_METHOD, "GET"))
			.andExpect(status().isOk())
			.andExpect(header().string(HttpHeaders.ACCESS_CONTROL_ALLOW_ORIGIN, BAEREN_ORIGIN));
	}

	@Test
	void originOfAnotherBusinessIsRejected() throws Exception {
		mvc.perform(as(SONNE, options("/orders")).header(HttpHeaders.ORIGIN, BAEREN_ORIGIN)
			.header(HttpHeaders.ACCESS_CONTROL_REQUEST_METHOD, "GET"))
			.andExpect(status().isForbidden())
			.andExpect(header().doesNotExist(HttpHeaders.ACCESS_CONTROL_ALLOW_ORIGIN));
	}

}
