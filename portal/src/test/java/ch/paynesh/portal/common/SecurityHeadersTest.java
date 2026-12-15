package ch.paynesh.portal.common;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.test.web.servlet.ResultActions;

import ch.paynesh.portal.support.PortalTest;

/** Design D2: links carry tokens, and pages load nothing from elsewhere. */
class SecurityHeadersTest extends PortalTest {

	@ParameterizedTest
	@ValueSource(strings = { "/register", "/confirm?t=x", "/licence", "/licence?b=x&t=x", "/nothing", "/signup-info",
			"/signup/style.css", "/signup/register.js" })
	void everyAnswerHasThem(String path) throws Exception {
		check(page(path));
	}

	@Test
	void alsoAnswersToForms() throws Exception {
		check(mvc.perform(form("baeren", "anna@example.com")));
		check(mvc.perform(post("/register")));
		check(mvc.perform(post("/licence/link")));
	}

	@Test
	void pagesHaveNoInlineScriptsOrStylesWhichThePolicyWouldBlock() throws Exception {
		for (String path : new String[] { "/register", "/licence", "/nothing" }) {
			assertThat(html(page(path))).doesNotContain("<script>").doesNotContain("style=").doesNotContain("<style");
		}
	}

	private static void check(ResultActions result) throws Exception {
		result.andExpect(header().string("Referrer-Policy", "no-referrer"))
			.andExpect(header().string("Content-Security-Policy", containsString("default-src 'none'")))
			.andExpect(header().string("Content-Security-Policy", containsString("frame-ancestors 'none'")))
			.andExpect(header().string("X-Content-Type-Options", "nosniff"));
	}

}
