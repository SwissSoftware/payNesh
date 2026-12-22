package ch.paynesh.pos.guest;

import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

import ch.paynesh.pos.support.IntegrationTest;

/**
 * Spec self-ordering, "Public endpoints are limited" (scenario "Too many submits"); change self-ordering, design D7:
 * only {@code /guest/**} and the payment webhook are open without login.
 */
class GuestSecurityTest extends IntegrationTest {

	@Test
	void staffEndpointsStayClosedForGuests() throws Exception {
		for (String path : new String[] { "/orders", "/menu", "/settings", "/tables", "/admin/payment-provider",
				"/admin/tables/qr-codes.pdf", "/exports/orders.csv", "/station/tickets" }) {
			mvc.perform(get(path)).andExpect(status().isUnauthorized());
		}
		mvc.perform(post("/orders").contentType(MediaType.APPLICATION_JSON).content("{}"))
			.andExpect(status().isUnauthorized());
		mvc.perform(get("/payments/webhook/payrexx")).andExpect(status().isUnauthorized());
	}

	@Test
	void guestEndpointsNeedNoLogin() throws Exception {
		mvc.perform(get("/guest/entry/unknown")).andExpect(status().is(not(401)));
		mvc.perform(post("/payments/webhook/payrexx").contentType(MediaType.APPLICATION_JSON).content("{}"))
			.andExpect(status().is(not(401)));
	}

	/** Scenario "Too many submits". */
	@Test
	void moreThanThirtySubmitsFromOneAddressAreRejectedForFifteenMinutes() throws Exception {
		for (int i = 0; i < 30; i++) {
			mvc.perform(submit("10.1.1.1")).andExpect(status().is(not(429)));
		}
		mvc.perform(submit("10.1.1.1")).andExpect(status().isTooManyRequests())
			.andExpect(jsonPath("$.detail").value("Too many requests, please try again later or order with the staff"));
		// Another address and reads from the same address are not affected.
		mvc.perform(submit("10.1.1.2")).andExpect(status().is(not(429)));
		mvc.perform(get("/guest/entry/x").with(r -> {
			r.setRemoteAddr("10.1.1.1");
			return r;
		})).andExpect(status().is(not(429)));

		clock.advance(java.time.Duration.ofMinutes(14));
		mvc.perform(submit("10.1.1.1")).andExpect(status().isTooManyRequests());
		clock.advance(java.time.Duration.ofMinutes(2));
		mvc.perform(submit("10.1.1.1")).andExpect(status().is(not(429)));
	}

	private static org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder submit(String address) {
		return post("/guest/orders").contentType(MediaType.APPLICATION_JSON).content("{}").with(r -> {
			r.setRemoteAddr(address);
			return r;
		});
	}

}
