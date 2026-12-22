package ch.paynesh.pos.guest;

import java.util.Optional;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

import ch.paynesh.pos.table.DiningTable;

/** QR tokens of tables and of the business (change self-ordering, design D8). */
@Repository
public class GuestRepository {

	private final JdbcClient jdbc;

	public GuestRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	public Optional<DiningTable> findTableByToken(String token) {
		return jdbc.sql("SELECT id, number, name, active, group_id FROM dining_table WHERE qr_token = ?")
			.param(token)
			.query((rs, n) -> new DiningTable(rs.getLong("id"), rs.getString("number"), rs.getString("name"),
					rs.getBoolean("active"), rs.getObject("group_id", Long.class)))
			.optional();
	}

	/** When a guest order was submitted. */
	public java.time.Instant createdAt(long orderId) {
		return jdbc.sql("SELECT created_at FROM orders WHERE id = ?")
			.param(orderId)
			.query(java.sql.Timestamp.class)
			.single()
			.toInstant();
	}

	/** The token of the business QR code for ordering without tables. */
	public String businessToken() {
		return jdbc.sql("SELECT guest_token FROM installation_settings WHERE id = 1").query(String.class).single();
	}

}
