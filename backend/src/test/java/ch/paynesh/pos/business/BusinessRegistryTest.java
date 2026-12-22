package ch.paynesh.pos.business;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;

import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

import ch.paynesh.pos.business.BusinessRegistry.Answer;
import ch.paynesh.pos.business.BusinessRegistry.Migration;

/** Reloading the registry (change share-hosted-backend, design D3); no database is touched. */
class BusinessRegistryTest {

	@TempDir
	Path dir;

	BusinessRegistry registry;

	@BeforeEach
	void setUp() {
		registry = new BusinessRegistry(dir, "jdbc:postgresql://localhost:1/", 3, Duration.ofSeconds(10));
	}

	@AfterEach
	void tearDown() {
		registry.destroy();
	}

	private void write(String code, String state) throws IOException {
		Files.writeString(dir.resolve(code + ".env"), "POS_TENANT_STATE=" + state + "\nPOS_DB_PASSWORD=pw\n");
	}

	@Test
	void newRunningBusinessIsMigratedAndServedOnlyAfterwards() throws IOException {
		write("baeren", "creating");
		write("sonne", "suspended");

		var changes = registry.reload();

		assertThat(changes.toMigrate()).containsExactly("baeren");
		assertThat(changes.stopped()).isEmpty();
		assertThat(registry.answer("baeren")).isEqualTo(Answer.NOT_AVAILABLE);
		registry.migration("baeren", Migration.DONE, null);
		assertThat(registry.answer("baeren")).isEqualTo(Answer.SERVE);
		assertThat(registry.answer("sonne")).isEqualTo(Answer.NOT_AVAILABLE);
		assertThat(registry.answer("linde")).isEqualTo(Answer.NOT_AVAILABLE);
		assertThat(registry.served()).containsExactly("baeren");
	}

	@Test
	void stateChangesTakeEffectOnReload() throws IOException {
		write("baeren", "active");
		registry.reload();
		registry.migration("baeren", Migration.DONE, null);

		for (String state : new String[] { "suspended", "trial-ended", "restoring", "updating" }) {
			write("baeren", state);
			var stopped = registry.reload();
			assertThat(stopped.stopped()).as(state).containsExactly("baeren");
			assertThat(registry.answer("baeren")).as(state).isEqualTo(Answer.NOT_AVAILABLE);

			// Running again: migrated again first, e.g. after a restore of an older dump.
			write("baeren", "active");
			assertThat(registry.reload().toMigrate()).as(state).containsExactly("baeren");
			registry.migration("baeren", Migration.DONE, null);
			assertThat(registry.answer("baeren")).as(state).isEqualTo(Answer.SERVE);
		}
	}

	@Test
	void unchangedReloadDoesNothing() throws IOException {
		write("baeren", "active");
		registry.reload();
		registry.migration("baeren", Migration.DONE, null);

		var changes = registry.reload();

		assertThat(changes.toMigrate()).isEmpty();
		assertThat(changes.stopped()).isEmpty();
	}

	@Test
	void failedMigrationIsRetriedOnReload() throws IOException {
		write("baeren", "active");
		registry.reload();
		registry.migration("baeren", Migration.FAILED, "relation \"category\" already exists");

		assertThat(registry.answer("baeren")).isEqualTo(Answer.NOT_AVAILABLE);
		assertThat(registry.list()).singleElement()
			.satisfies(b -> assertThat(b.migrationError()).contains("category"));
		assertThat(registry.reload().toMigrate()).containsExactly("baeren");
	}

	@Test
	void removedBusinessIsDropped() throws IOException {
		write("baeren", "active");
		registry.reload();
		registry.migration("baeren", Migration.DONE, null);
		Files.delete(dir.resolve("baeren.env"));

		assertThat(registry.reload().stopped()).containsExactly("baeren");
		assertThat(registry.answer("baeren")).isEqualTo(Answer.NOT_AVAILABLE);
		assertThat(registry.list()).isEmpty();
	}

	@Test
	void connectionOfAStoppedBusinessIsRefused() throws IOException {
		write("baeren", "suspended");
		registry.reload();

		org.assertj.core.api.Assertions.assertThatThrownBy(() -> registry.connection("baeren"))
			.isInstanceOf(BusinessUnavailableException.class);
		org.assertj.core.api.Assertions.assertThatThrownBy(() -> registry.connection("nobody"))
			.isInstanceOf(BusinessUnavailableException.class);
	}

}
