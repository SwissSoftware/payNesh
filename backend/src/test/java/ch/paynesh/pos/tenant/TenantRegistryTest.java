package ch.paynesh.pos.tenant;

import static org.assertj.core.api.Assertions.assertThat;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.api.io.TempDir;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;

/** The registry file of the shared backend (design D4, task 2.1). */
@ExtendWith(OutputCaptureExtension.class)
class TenantRegistryTest {

	@TempDir
	Path dir;

	private final List<String> calls = new ArrayList<>();

	private final TenantLifecycle lifecycle = new TenantLifecycle(Tenants.shared(), new TenantPools(), null,
			Path.of("images"), new String[0]) {

		@Override
		public void add(TenantRegistry.Entry entry) {
			calls.add("add " + entry.code() + " " + entry.dbPassword());
		}

		@Override
		public void remove(String code) {
			calls.add("remove " + code);
		}

	};

	private TenantRegistry registry() {
		return new TenantRegistry(dir.resolve("shared.json"), lifecycle);
	}

	private void write(String json) throws Exception {
		Files.writeString(dir.resolve("shared.json"), json);
	}

	private static String business(String code, String password) {
		return """
				{"code":"%s","dbUrl":"jdbc:postgresql://db:5432/pos_%s","dbUser":"pos_%s","dbPassword":"%s",
				 "initialLanguage":"de"}""".formatted(code, code, code, password);
	}

	private static String file(String... businesses) {
		return "{\"businesses\":[" + String.join(",", businesses) + "]}";
	}

	@Test
	void addsTheBusinessesOfTheFile() throws Exception {
		write(file(business("baeren", "p1"), business("sonne", "p2")));
		var registry = registry();

		registry.reload();

		assertThat(calls).containsExactly("add baeren p1", "add sonne p2");
		assertThat(registry.entries().get("baeren").initialLanguage()).isEqualTo("de");
	}

	@Test
	void unchangedFileDoesNothing() throws Exception {
		write(file(business("baeren", "p1")));
		var registry = registry();
		registry.reload();
		calls.clear();

		registry.reload();

		assertThat(calls).isEmpty();
	}

	@Test
	void addsAndRemovesWhatChanged() throws Exception {
		write(file(business("baeren", "p1"), business("sonne", "p2")));
		var registry = registry();
		registry.reload();
		calls.clear();

		write(file(business("sonne", "p2"), business("tanne", "p3")));
		registry.reload();

		assertThat(calls).containsExactly("remove baeren", "add tanne p3");
		assertThat(registry.entries()).containsOnlyKeys("sonne", "tanne");
	}

	@Test
	void changedPasswordReloadsTheBusiness() throws Exception {
		write(file(business("baeren", "p1")));
		var registry = registry();
		registry.reload();
		calls.clear();

		write(file(business("baeren", "new-password")));
		registry.reload();

		assertThat(calls).containsExactly("remove baeren", "add baeren new-password");
	}

	@Test
	void malformedFileKeepsTheLastGoodStateAndLogsAnError(CapturedOutput output) throws Exception {
		write(file(business("baeren", "p1")));
		var registry = registry();
		registry.reload();
		calls.clear();

		write("{\"businesses\": [ {\"code\": \"sonne\" ");
		registry.reload();
		write(file(business("baeren", "p1"), "{\"code\":\"x\",\"dbUrl\":\"u\",\"dbUser\":\"u\",\"dbPassword\":\"p\"}"));
		registry.reload();
		write(file(business("baeren", "p1"), business("baeren", "p2")));
		registry.reload();

		assertThat(calls).isEmpty();
		assertThat(registry.entries()).containsOnlyKeys("baeren");
		assertThat(output.getOut()).contains("Business registry").contains("is invalid");
		assertThat(output.getOut()).contains("invalid business code 'x'").contains("listed twice");
		assertThat(output.getOut()).doesNotContain("p1");
	}

	@Test
	void missingFileServesNoBusiness() throws Exception {
		write(file(business("baeren", "p1")));
		var registry = registry();
		registry.reload();
		calls.clear();

		Files.delete(dir.resolve("shared.json"));
		registry.reload();

		assertThat(calls).containsExactly("remove baeren");
	}

}
