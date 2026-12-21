package ch.paynesh.pos.common;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.jdbc.core.simple.JdbcClient;

import ch.paynesh.pos.TestcontainersConfiguration;

@SpringBootTest
@Import(TestcontainersConfiguration.class)
class MigrationTest {

	@Autowired
	JdbcClient jdbc;

	@Test
	void baselineMigrationAppliesToEmptyDatabase() {
		var applied = jdbc.sql("SELECT version FROM flyway_schema_history WHERE success ORDER BY installed_rank")
			.query(String.class)
			.list();
		assertThat(applied).contains("1");
	}

	/** Change add-registration-and-trial, design D5: no plan by default, at most one row, a trial needs a last day. */
	@Test
	void licenseTableIsEmptyAndHoldsAtMostOneValidRow() {
		assertThat(jdbc.sql("SELECT count(*) FROM installation_license").query(Long.class).single()).isZero();
		assertThatThrownBy(() -> jdbc.sql("INSERT INTO installation_license (plan) VALUES ('trial')").update())
			.hasMessageContaining("installation_license_trial_ends");
		assertThatThrownBy(() -> jdbc.sql("INSERT INTO installation_license (id, plan) VALUES (2, 'licensed')").update())
			.isInstanceOf(DataIntegrityViolationException.class);
		jdbc.sql("INSERT INTO installation_license (plan) VALUES ('licensed')").update();
		try {
			assertThatThrownBy(() -> jdbc.sql("INSERT INTO installation_license (plan) VALUES ('licensed')").update())
				.isInstanceOf(DataIntegrityViolationException.class);
		}
		finally {
			jdbc.sql("DELETE FROM installation_license").update();
		}
	}

	@Test
	void freshDatabaseHasOneSettingsRowWithTheEventTemplate() {
		assertThat(jdbc.sql("""
				SELECT template || ':' || feature_tables || ':' || feature_stations || ':' || feature_customers
				FROM installation_settings""").query(String.class).list()).containsExactly("event:true:true:false");
	}

	/** Change add-optional-inventory, design D1: inventory off, items untracked, stock within 0 to 99 999. */
	@Test
	void freshDatabaseHasInventoryOffAndStockChecks() {
		assertThat(jdbc.sql("SELECT feature_inventory FROM installation_settings").query(Boolean.class).single())
			.isFalse();
		assertThat(jdbc.sql("""
				SELECT column_default FROM information_schema.columns
				WHERE table_name = 'menu_item' AND column_name = 'stock_tracked'""").query(String.class).single())
			.isEqualTo("false");
		assertThat(jdbc.sql("""
				SELECT count(*) FROM information_schema.check_constraints
				WHERE constraint_name IN ('menu_item_stock_qty_range', 'menu_item_stock_min_range',
				    'menu_item_tracked_has_stock')""").query(Long.class).single()).isEqualTo(3);
	}

}
