package ch.paynesh.pos.tenant;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.http.HttpHeaders;

import ch.paynesh.pos.support.SharedTenancyTest;

/** Which business a request is for (design D2, task 2.4). */
@ExtendWith(OutputCaptureExtension.class)
class SharedFilterTest extends SharedTenancyTest {

	private void name(String code, String name) {
		in(code, () -> jdbc.sql("UPDATE installation_settings SET business_name = ?").param(name).update());
	}

	@Test
	void headerFromCaddySelectsTheBusiness() throws Exception {
		name(BAEREN, "Bären");
		name(SONNE, "Sonne");

		mvc.perform(as(BAEREN, get("/installation"))).andExpect(jsonPath("$.businessName").value("Bären"));
		mvc.perform(as(SONNE, get("/installation"))).andExpect(jsonPath("$.businessName").value("Sonne"));
	}

	@Test
	void headerFromAnUntrustedAddressIsIgnored(CapturedOutput output) throws Exception {
		mvc.perform(as(SONNE, get("/installation")).with(request -> {
			request.setRemoteAddr("203.0.113.9");
			return request;
		})).andExpect(status().isNotFound());
		assertThat(output.getOut()).contains("X-Paynesh-Business from untrusted address 203.0.113.9 ignored");
	}

	@Test
	void clientAddressTakenFromXForwardedForOfATrustedProxyCounts() throws Exception {
		// Tomcat's RemoteIpValve replaced the proxy's address by the client's and marked the request as forwarded.
		mvc.perform(as(SONNE, get("/installation")).with(request -> {
			request.setRemoteAddr("203.0.113.9");
			request.setAttribute(TenantFilter.FORWARDED_ATTRIBUTE, Boolean.TRUE);
			return request;
		})).andExpect(status().isOk());
	}

	@Test
	void withoutBusinessOnlyTheProcessHealthAnswers() throws Exception {
		mvc.perform(get("/installation")).andExpect(status().isNotFound());
		mvc.perform(get("/health")).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("UP"));
	}

	@Test
	void unknownBusinessIsNotFoundBeforeAuthentication() throws Exception {
		mvc.perform(as("linde", get("/orders")).header(HttpHeaders.AUTHORIZATION, "Bearer x"))
			.andExpect(status().isNotFound())
			.andExpect(jsonPath("$.status").value(404));
	}

	@Test
	void knownBusinessStillNeedsALogin() throws Exception {
		mvc.perform(as(BAEREN, get("/orders"))).andExpect(status().isUnauthorized());
	}

	@Test
	void businessThatIsNotReadyAnswers503WithRetryAfter() throws Exception {
		mvc.perform(as(BROKEN, get("/installation")))
			.andExpect(status().isServiceUnavailable())
			.andExpect(header().string("Retry-After", "10"))
			.andExpect(header().string(TenantFilter.STATE_HEADER, "failed"));
	}

	@Test
	void hostOfAnotherBusinessIsLogged(CapturedOutput output) throws Exception {
		name(BAEREN, "Bären");

		mvc.perform(get("/installation").header(TenantFilter.HEADER, BAEREN).header("Host", "sonne.paynesh.test"))
			.andExpect(jsonPath("$.businessName").value("Bären"));

		assertThat(output.getOut()).contains("Request for business baeren arrived with Host sonne.paynesh.test");
	}

}
