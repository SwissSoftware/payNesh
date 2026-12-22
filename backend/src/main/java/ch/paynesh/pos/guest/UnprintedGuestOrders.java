package ch.paynesh.pos.guest;

import java.sql.Timestamp;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Service;

import ch.paynesh.pos.printing.PrinterState;
import ch.paynesh.pos.printing.PrinterStatusMonitor;

/**
 * Paid guest orders whose tickets are still not printed 5 minutes after the payment (spec self-ordering, "Paid but
 * unprinted warning"; change self-ordering, design D13). Staff must react: the guest paid and waits.
 */
@Service
public class UnprintedGuestOrders {

	static final Duration AFTER = Duration.ofMinutes(5);

	private final JdbcClient jdbc;

	private final PrinterStatusMonitor monitor;

	private final Clock clock;

	public UnprintedGuestOrders(JdbcClient jdbc, PrinterStatusMonitor monitor, Clock clock) {
		this.jdbc = jdbc;
		this.monitor = monitor;
		this.clock = clock;
	}

	/**
	 * {@code problem} says why, e.g. "Kitchen: paper end", from the printer's state if it is not ready, else the last
	 * error of the ticket, else "Kitchen: pending".
	 */
	public record Unprinted(long orderId, String guestName, String tableLabel, Instant sentAt, List<String> problems) {
	}

	public List<Unprinted> find() {
		record Row(long orderId, String guestName, String tableLabel, Instant sentAt, Long printerId,
				String printerName, String status, String lastError) {
		}
		List<Row> rows = jdbc.sql("""
				SELECT o.id AS order_id, o.guest_name, o.table_label, o.sent_at, j.printer_id, p.name AS printer_name,
				       j.status, j.last_error
				FROM orders o
				JOIN print_job j ON j.order_id = o.id
				LEFT JOIN printer p ON p.id = j.printer_id
				WHERE o.source = 'guest' AND o.status = 'sent' AND o.sent_at < ?
				  AND j.status <> 'printed'
				  AND NOT EXISTS (SELECT 1 FROM print_job r WHERE r.reprint_of = j.id)
				ORDER BY o.sent_at, o.id, j.id""")
			.param(Timestamp.from(clock.instant().minus(AFTER)))
			.query((rs, n) -> new Row(rs.getLong("order_id"), rs.getString("guest_name"), rs.getString("table_label"),
					rs.getTimestamp("sent_at").toInstant(), rs.getObject("printer_id", Long.class),
					rs.getString("printer_name"), rs.getString("status"), rs.getString("last_error")))
			.list();
		Map<Long, Unprinted> byOrder = new LinkedHashMap<>();
		for (Row r : rows) {
			String problem = problem(r.printerId(), r.printerName(), r.status(), r.lastError());
			byOrder.computeIfAbsent(r.orderId(),
					id -> new Unprinted(id, r.guestName(), r.tableLabel(), r.sentAt(), new ArrayList<>()));
			List<String> problems = byOrder.get(r.orderId()).problems();
			if (!problems.contains(problem)) {
				problems.add(problem);
			}
		}
		return List.copyOf(byOrder.values());
	}

	private String problem(Long printerId, String printerName, String status, String lastError) {
		String name = printerName == null ? "-" : printerName;
		if (printerId != null) {
			PrinterState state = monitor.status(printerId).state();
			if (state != PrinterState.READY && state != PrinterState.UNKNOWN) {
				return name + ": " + state.apiValue();
			}
		}
		if (lastError != null && !lastError.isBlank()) {
			return name + ": " + lastError;
		}
		return name + ": " + status;
	}

}
