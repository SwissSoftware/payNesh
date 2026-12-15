package ch.paynesh.portal.licence;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.web.servlet.ResultActions;

import ch.paynesh.portal.common.Language;
import ch.paynesh.portal.support.PortalTest;

/** Spec trial-licensing: "Licence request" and "Access to the licence request". */
class LicenceTest extends PortalTest {

	@Autowired
	LicenceLinks links;

	private String link;

	@BeforeEach
	void trial() throws Exception {
		confirmed("baeren", "anna@example.com");
		ready("baeren", "2099-03-31");
		smtp.received().clear();
		link = links.link("baeren", 1, Language.DE).substring("https://paynesh.test".length());
	}

	@Test
	void aRequestInformsTheOperatorAndTheContactAndChangesNothing() throws Exception {
		assertThat(html(page(link).andExpect(status().isOk()))).contains("Lizenz anfordern")
			.contains("value=\"Restaurant Bären\"")
			.contains("anna@example.com");

		assertThat(html(request("Bären AG", "Gasse 1\n3000 Bern").andExpect(status().isOk())))
			.contains("Wir haben Ihre Anfrage erhalten");

		assertThat(mails()).hasSize(2);
		assertThat(smtp.received().get(0)).satisfies(m -> {
			assertThat(m.to()).isEqualTo("operator@paynesh.test");
			assertThat(m.subject()).isEqualTo("Licence request: baeren");
			assertThat(m.text()).contains("Bären AG").contains("Gasse 1\n3000 Bern").contains("tenant.sh license baeren");
		});
		assertThat(smtp.received().get(1)).satisfies(m -> {
			assertThat(m.to()).isEqualTo("anna@example.com");
			assertThat(m.subject()).isEqualTo("Wir haben Ihre Lizenzanfrage erhalten");
		});
		assertThat(jdbc.sql("SELECT plan || valid_until FROM hosted_business").query(String.class).single())
			.isEqualTo("trial2099-03-31");
	}

	@Test
	void theLinkWorksAfterTheEndOfTheTrial() throws Exception {
		mirror("baeren", "trial", "2020-01-01", "trial-ended");
		page(link).andExpect(status().isOk());
		request("Bären AG", "Gasse 1").andExpect(status().isOk());
	}

	@Test
	void aSecondRequestUpdatesTheOpenOne() throws Exception {
		request("Bären AG", "Gasse 1");
		assertThat(html(page(link))).contains("Sie haben bereits eine Anfrage gesendet").contains("value=\"Bären AG\"");
		request("Bären GmbH", "Gasse 2");

		assertThat(jdbc.sql("SELECT billing_name || ':' || status FROM licence_request").query(String.class).list())
			.containsExactly("Bären GmbH:open");
		assertThat(mails()).hasSize(4);
		assertThat(smtp.received().get(2).text()).contains("Changed licence request").contains("Bären GmbH");
	}

	@Test
	void missingBillingDetailsAreReportedAndTheOthersKept() throws Exception {
		assertThat(html(request("Bären AG", " ").andExpect(status().isBadRequest())))
			.contains("id=\"billingAddress-error\"")
			.contains("value=\"Bären AG\"");
		assertThat(mails()).isEmpty();
	}

	@Test
	void onlyThePersonalLinkOpensTheRequest() throws Exception {
		mirror("sonne", "licensed", null, "active");
		page("/licence?b=baeren&t=wrong").andExpect(status().isNotFound());
		page(link.replace("b=baeren", "b=sonne")).andExpect(status().isNotFound());
		mvc.perform(post("/licence").param("b", "baeren").param("t", "wrong")).andExpect(status().isNotFound());
		jdbc.sql("UPDATE hosted_business SET license_link_version = 2").update();
		page(link).andExpect(status().isNotFound());
	}

	@Test
	void theLinkIsSentAgainOnlyToTheRegisteredAddressWithTheSameAnswer() throws Exception {
		String wrong = html(resend("baeren", "eve@example.com").andExpect(status().isOk()));
		String unknown = html(resend("nobody", "anna@example.com").andExpect(status().isOk()));
		assertThat(mails()).isEmpty();

		String right = html(resend("baeren", "Anna@Example.com").andExpect(status().isOk()));

		assertThat(wrong).isEqualTo(right).isEqualTo(unknown);
		assertThat(mails()).singleElement().satisfies(m -> {
			assertThat(m.to()).isEqualTo("anna@example.com");
			assertThat(linkIn(m)).isEqualTo(link);
		});
	}

	@Test
	void requestsForLinksAreLimitedToo() throws Exception {
		for (int i = 0; i < 5; i++) {
			resend("baeren", "eve@example.com").andExpect(status().isOk());
		}
		resend("baeren", "anna@example.com").andExpect(status().isTooManyRequests());
		assertThat(mails()).isEmpty();
	}

	private ResultActions resend(String code, String email) throws Exception {
		return mvc.perform(post("/licence/link").param("code", code).param("email", email).param("lang", "de"));
	}

	private ResultActions request(String name, String address) throws Exception {
		return mvc.perform(post("/licence").param("b", "baeren")
			.param("t", param(link, "t"))
			.param("lang", "de")
			.param("billingName", name)
			.param("billingAddress", address)
			.param("contact", "Anna Müller, 031 000 00 00"));
	}

}
