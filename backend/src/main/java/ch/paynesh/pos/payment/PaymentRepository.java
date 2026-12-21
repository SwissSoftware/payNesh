package ch.paynesh.pos.payment;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.Optional;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import ch.paynesh.pos.payment.PaymentProvider.PaymentStatus;

/** One payment at the provider per guest order (change self-ordering, design D3). */
@Repository
public class PaymentRepository {

	private static final String COLUMNS = """
			id, order_id, provider, provider_ref, status, amount_rappen, currency, payment_url, created_at, updated_at""";

	private final JdbcClient jdbc;

	public PaymentRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	public record Payment(long id, long orderId, String provider, String providerRef, PaymentStatus status,
			long amountRappen, String currency, String paymentUrl, Instant createdAt, Instant updatedAt) {
	}

	public void insert(long orderId, String provider, String providerRef, long amountRappen, String currency,
			String paymentUrl, Instant now) {
		jdbc.sql("""
				INSERT INTO payment (order_id, provider, provider_ref, status, amount_rappen, currency, payment_url,
				                     created_at, updated_at)
				VALUES (?, ?, ?, 'open', ?, ?, ?, ?, ?)""")
			.params(orderId, provider, providerRef, amountRappen, currency, paymentUrl, Timestamp.from(now),
					Timestamp.from(now))
			.update();
	}

	public Optional<Payment> findByOrder(long orderId) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payment WHERE order_id = ?")
			.param(orderId)
			.query(PaymentRepository::map)
			.optional();
	}

	public Optional<Payment> findByProviderRef(String provider, String providerRef) {
		return jdbc.sql("SELECT " + COLUMNS + " FROM payment WHERE provider = ? AND provider_ref = ?")
			.params(provider, providerRef)
			.query(PaymentRepository::map)
			.optional();
	}

	public void updateStatus(long id, PaymentStatus status, Instant now) {
		jdbc.sql("UPDATE payment SET status = ?, updated_at = ? WHERE id = ?")
			.params(status.dbValue(), Timestamp.from(now), id)
			.update();
	}

	private static Payment map(ResultSet rs, int n) throws SQLException {
		return new Payment(rs.getLong("id"), rs.getLong("order_id"), rs.getString("provider"),
				rs.getString("provider_ref"), PaymentStatus.fromDb(rs.getString("status")), rs.getLong("amount_rappen"),
				rs.getString("currency").trim(), rs.getString("payment_url"), rs.getTimestamp("created_at").toInstant(),
				rs.getTimestamp("updated_at").toInstant());
	}

}
