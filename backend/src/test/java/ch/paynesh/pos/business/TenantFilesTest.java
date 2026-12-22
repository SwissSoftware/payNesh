package ch.paynesh.pos.business;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

/** Reading tenants/*.env (change share-hosted-backend, design D3). */
class TenantFilesTest {

	@TempDir
	Path dir;

	@Test
	void readsStatePasswordAndLanguageLikeEnvvalInLibSh() throws IOException {
		Files.writeString(dir.resolve("baeren.env"), """
				POS_TENANT_CODE=baeren
				POS_TENANT_NAME="Restaurant Bären"
				POS_TENANT_STATE=creating
				POS_DB_PASSWORD=old
				POS_DB_PASSWORD="s3cret"
				POS_INITIAL_LANGUAGE=fr
				""");

		var tenant = TenantFiles.read(dir).get("baeren");

		assertThat(tenant.state()).isEqualTo(BusinessState.CREATING);
		assertThat(tenant.dbPassword()).isEqualTo("s3cret");
		assertThat(tenant.initialLanguage()).isEqualTo("fr");
		assertThat(tenant.role()).isEqualTo("pos_baeren");
		assertThat(tenant.toString()).doesNotContain("s3cret");
	}

	@ParameterizedTest
	@CsvSource({ "active, true", "creating, true", "suspended, false", "trial-ended, false", "restoring, false",
			"updating, false", "deleted, false" })
	void onlyActiveAndCreatingRun(String state, boolean running) {
		var tenant = TenantFiles.parse("sonne", List.of("POS_TENANT_STATE=" + state, "POS_DB_PASSWORD=x")).orElseThrow();
		assertThat(tenant.state().running()).isEqualTo(running);
		assertThat(tenant.state().value()).isEqualTo(state.equals("deleted") ? "unknown" : state);
	}

	@Test
	void hyphenatedCodeGetsTheRoleOfRoleOf() {
		assertThat(TenantFiles.roleOf("cafe-linde")).isEqualTo("pos_cafe_linde");
	}

	@Test
	void skipsInvalidCodesFilesWithoutPasswordAndOtherFiles() throws IOException {
		Files.writeString(dir.resolve("Bad_Code.env"), "POS_TENANT_STATE=active\nPOS_DB_PASSWORD=x\n");
		Files.writeString(dir.resolve("nopass.env"), "POS_TENANT_STATE=active\n");
		Files.writeString(dir.resolve("linde.plan"), "POS_PLAN=trial\n");
		Files.writeString(dir.resolve("linde.env"), "POS_TENANT_STATE=active\nPOS_DB_PASSWORD=x\n");

		assertThat(TenantFiles.read(dir)).containsOnlyKeys("linde");
	}

}
