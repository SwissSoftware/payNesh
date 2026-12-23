package ch.paynesh.pos;

import static org.assertj.core.api.Assertions.assertThat;

import com.zaxxer.hikari.HikariDataSource;
import javax.sql.DataSource;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.context.annotation.Import;

/** The pool size comes from the environment (change tune-hosted-backend-resources, design D1). */
@Import(TestcontainersConfiguration.class)
@SpringBootTest(properties = {"POS_DB_POOL_SIZE=3", "POS_DB_POOL_MIN_IDLE=1"})
class ConnectionPoolSettingsTest {

	@Autowired
	DataSource dataSource;

	@Test
	void poolSizeFromEnvironment() {
		HikariDataSource hikari = (HikariDataSource) dataSource;
		assertThat(hikari.getMaximumPoolSize()).isEqualTo(3);
		assertThat(hikari.getMinimumIdle()).isEqualTo(1);
	}

}
