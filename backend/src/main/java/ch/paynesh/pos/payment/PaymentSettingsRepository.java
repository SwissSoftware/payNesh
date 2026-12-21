package ch.paynesh.pos.payment;

import java.sql.Timestamp;
import java.time.Instant;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** The payment provider columns of {@code installation_settings} (change self-ordering, design D3). */
@Repository
public class PaymentSettingsRepository {

	private final JdbcClient jdbc;

	public PaymentSettingsRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	/** {@code provider} and {@code instance} are null until saved; {@code secret} is never sent to clients. */
	public record PaymentSettings(String provider, String instance, String secret) {

		public boolean configured() {
			return provider != null && instance != null && secret != null;
		}

		@Override
		public String toString() {
			return "PaymentSettings[provider=" + provider + ", instance=" + instance + "]";
		}

	}

	public PaymentSettings get() {
		return jdbc.sql("SELECT payment_provider, payment_instance, payment_secret FROM installation_settings WHERE id = 1")
			.query((rs, n) -> new PaymentSettings(rs.getString(1), rs.getString(2), rs.getString(3)))
			.single();
	}

	public PaymentSettings lockForUpdate() {
		return jdbc.sql("""
				SELECT payment_provider, payment_instance, payment_secret FROM installation_settings WHERE id = 1
				FOR UPDATE""")
			.query((rs, n) -> new PaymentSettings(rs.getString(1), rs.getString(2), rs.getString(3)))
			.single();
	}

	public void update(PaymentSettings s, Instant now) {
		jdbc.sql("""
				UPDATE installation_settings SET payment_provider = ?, payment_instance = ?, payment_secret = ?,
				    updated_at = ?
				WHERE id = 1""")
			.params(s.provider(), s.instance(), s.secret(), Timestamp.from(now))
			.update();
	}

}
