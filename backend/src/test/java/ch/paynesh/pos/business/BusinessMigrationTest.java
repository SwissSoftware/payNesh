package ch.paynesh.pos.business;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.regex.Pattern;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;

import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.staff.Role;
import ch.paynesh.pos.support.MultiBusinessTest;

/** Migration and first admin per business (change share-hosted-backend, design D5; tasks 2.2, 2.3). */
@ExtendWith(OutputCaptureExtension.class)
class BusinessMigrationTest extends MultiBusinessTest {

	@Test
	void failedMigrationMakesOnlyThatBusinessUnavailable() throws Exception {
		createDatabase("ahorn");
		// A table the first migration creates too, e.g. left over from a manual import.
		superuser("pos_ahorn", "CREATE TABLE category (id INT)", "ALTER TABLE category OWNER TO pos_ahorn");
		writeTenant("ahorn", "active", "");
		try {
			reloadAndWait();

			mvc.perform(get("/internal/businesses").with(managementPort()))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$[?(@.code == 'ahorn')].migration").value("failed"))
				.andExpect(jsonPath("$[?(@.code == 'ahorn')].served").value(false))
				.andExpect(jsonPath("$[?(@.code == 'ahorn')].migrationError").isNotEmpty())
				.andExpect(jsonPath("$[?(@.code == 'baeren')].migration").value("done"));
			mvc.perform(get("/health").with(at("ahorn"))).andExpect(status().isServiceUnavailable());
			mvc.perform(get("/health").with(at(BAEREN)))
				.andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("UP"));

			// Fixed by the operator: the next reload migrates it.
			superuser("pos_ahorn", "DROP TABLE category");
			reloadAndWait();
			mvc.perform(get("/health").with(at("ahorn"))).andExpect(status().isOk());
		}
		finally {
			removeTenant("ahorn");
			reloadAndWait();
		}
	}

	@Test
	void eachNewBusinessGetsItsFirstAdminAndPinLine(CapturedOutput output) throws Exception {
		createDatabase("linde");
		createDatabase("tanne");
		writeTenant("linde", "creating", "fr");
		writeTenant("tanne", "creating", "");
		try {
			reloadAndWait();

			for (String code : new String[] { "linde", "tanne" }) {
				var matcher = Pattern.compile("\\[" + code + "\\] .*Business " + code
						+ ": first admin created\\. Username: admin  One-time PIN: (\\d{6})")
					.matcher(output.getOut());
				assertThat(matcher.find()).as(code).isTrue();
				assertThat(in(code, () -> staffRepository.findAll())).singleElement()
					.satisfies(s -> assertThat(s.role()).isEqualTo(Role.ADMIN));
				login(code, "admin", matcher.group(1));
			}
			assertThat(in("linde", () -> settingsService.language())).isEqualTo(Language.FR);
			assertThat(in("tanne", () -> settingsService.language())).isNotEqualTo(Language.FR);

			// A reload does not create a second admin.
			reloadAndWait();
			assertThat(in("linde", () -> staffRepository.findAll())).hasSize(1);
		}
		finally {
			removeTenant("linde");
			removeTenant("tanne");
			reloadAndWait();
		}
	}

}
