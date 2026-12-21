package ch.paynesh.pos.inventory;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;

import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/**
 * Stock columns of {@code menu_item} and the {@code stock_movement} journal (change add-optional-inventory, design
 * D1). Every stock change locks the item row first, so sales and admin changes serialize per item (design D2).
 */
@Repository
public class InventoryRepository {

	/** {@code reserved} sums the reservations of orders waiting for payment (change self-ordering, design D5). */
	private static final String ITEM_COLUMNS = """
			mi.id, mi.category_id, mi.name, mi.stock_tracked, mi.stock_qty, mi.stock_min,
			(SELECT coalesce(sum(r.qty), 0) FROM stock_reservation r WHERE r.menu_item_id = mi.id) AS reserved""";

	private final JdbcClient jdbc;

	public InventoryRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	/**
	 * The stock of one menu item. {@code stock} and {@code minStock} are only meaningful while tracked.
	 * {@code reserved} is the quantity held by orders waiting for payment (change self-ordering, design D5).
	 */
	public record StockItem(long id, long categoryId, String name, boolean tracked, Integer stock, Integer minStock,
			int reserved) {

		/** Stock minus reservations, never below 0 (spec inventory, "Reserved stock is not available"). */
		public int available() {
			return stock == null ? 0 : Math.max(0, stock - reserved);
		}

		/** At or below the minimum stock (spec inventory, "Minimum stock warning"). */
		public boolean low() {
			return tracked && minStock != null && stock != null && stock <= minStock;
		}

	}

	/**
	 * A journal entry; {@code staffName} is the display name of who caused it, both null for the sale of a guest order
	 * (change self-ordering, design D5).
	 */
	public record Movement(long id, Instant createdAt, Long menuItemId, String itemName, String kind, int delta,
			int stockAfter, Long staffId, String staffName, String note, Long orderId, Long orderLineId) {
	}

	/**
	 * One item locked until the transaction ends. The stock and reservations are read by a second statement after the
	 * lock is held, so they include everything committed while this one waited (change self-ordering, design D5).
	 */
	public Optional<StockItem> lock(long itemId) {
		if (jdbc.sql("SELECT id FROM menu_item WHERE id = ? FOR UPDATE").param(itemId).query(Long.class).optional()
			.isEmpty()) {
			return Optional.empty();
		}
		return jdbc.sql("SELECT " + ITEM_COLUMNS + " FROM menu_item mi WHERE mi.id = ?")
			.param(itemId)
			.query(InventoryRepository::mapItem)
			.optional();
	}

	/**
	 * The tracked ones of {@code itemIds}, locked in id order so two sends cannot deadlock (design D2), then read as in
	 * {@link #lock(long)}.
	 */
	public List<StockItem> lockTracked(Collection<Long> itemIds) {
		if (itemIds.isEmpty()) {
			return List.of();
		}
		List<Long> locked = jdbc.sql("SELECT id FROM menu_item WHERE id IN (:ids) AND stock_tracked ORDER BY id FOR UPDATE")
			.param("ids", itemIds)
			.query(Long.class)
			.list();
		if (locked.isEmpty()) {
			return List.of();
		}
		return jdbc.sql("SELECT " + ITEM_COLUMNS + " FROM menu_item mi WHERE mi.id IN (:ids) ORDER BY mi.id")
			.param("ids", locked)
			.query(InventoryRepository::mapItem)
			.list();
	}

	/** All items in display order of their categories. */
	public List<StockItem> findAll() {
		return jdbc.sql("SELECT " + ITEM_COLUMNS + """
				 FROM menu_item mi JOIN category c ON c.id = mi.category_id
				ORDER BY c.display_order, lower(c.name), mi.display_order, lower(mi.name)""")
			.query(InventoryRepository::mapItem)
			.list();
	}

	/**
	 * Ids of the tracked items without available stock, the "sold out" items of the order screen and the guest page
	 * (change self-ordering, design D5).
	 */
	public List<Long> findSoldOutIds() {
		return jdbc.sql("""
				SELECT mi.id FROM menu_item mi
				WHERE mi.stock_tracked
				  AND mi.stock_qty <= (SELECT coalesce(sum(r.qty), 0) FROM stock_reservation r WHERE r.menu_item_id = mi.id)""")
			.query(Long.class)
			.list();
	}

	// --- reservations (change self-ordering, design D5)

	public void insertReservation(long orderId, long itemId, int qty) {
		jdbc.sql("INSERT INTO stock_reservation (order_id, menu_item_id, qty) VALUES (?, ?, ?)")
			.params(orderId, itemId, qty)
			.update();
	}

	public void deleteReservations(long orderId) {
		jdbc.sql("DELETE FROM stock_reservation WHERE order_id = ?").param(orderId).update();
	}

	public void update(long itemId, boolean tracked, Integer stock, Integer minStock) {
		jdbc.sql("UPDATE menu_item SET stock_tracked = ?, stock_qty = ?, stock_min = ? WHERE id = ?")
			.params(tracked, stock, minStock, itemId)
			.update();
	}

	public void updateStock(long itemId, int stock) {
		jdbc.sql("UPDATE menu_item SET stock_qty = ? WHERE id = ?").params(stock, itemId).update();
	}

	public void insertMovement(Instant at, StockItem item, String kind, int delta, int stockAfter, Long staffId,
			String note, Long orderId, Long orderLineId) {
		jdbc.sql("""
				INSERT INTO stock_movement (created_at, menu_item_id, item_name, kind, delta, stock_after, staff_id, note,
				    order_id, order_line_id)
				VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""")
			.params(Timestamp.from(at), item.id(), item.name(), kind, delta, stockAfter, staffId, note, orderId,
					orderLineId)
			.update();
	}

	/**
	 * Pieces of {@code itemId} that the sale of {@code orderId} deducted and that no cancellation has added back yet
	 * (design D3); 0 if the order did not reduce the item's stock.
	 */
	public int unreversedSale(long orderId, long itemId) {
		int sum = jdbc.sql("""
				SELECT coalesce(sum(delta), 0) FROM stock_movement
				WHERE order_id = ? AND menu_item_id = ? AND kind IN ('sale', 'cancel')""")
			.params(orderId, itemId)
			.query(Integer.class)
			.single();
		return Math.max(0, -sum);
	}

	/** Entries with {@code from <= created_at < to}, of one item or all, newest first. */
	public List<Movement> findMovements(Instant from, Instant to, Long itemId) {
		return jdbc.sql("""
				SELECT m.id, m.created_at, m.menu_item_id, m.item_name, m.kind, m.delta, m.stock_after, m.staff_id,
				    s.display_name, m.note, m.order_id, m.order_line_id
				FROM stock_movement m LEFT JOIN staff s ON s.id = m.staff_id
				WHERE m.created_at >= ? AND m.created_at < ? AND (CAST(? AS BIGINT) IS NULL OR m.menu_item_id = ?)
				ORDER BY m.created_at DESC, m.id DESC""")
			.params(Timestamp.from(from), Timestamp.from(to), itemId, itemId)
			.query(InventoryRepository::mapMovement)
			.list();
	}

	private static StockItem mapItem(ResultSet rs, int n) throws SQLException {
		return new StockItem(rs.getLong("id"), rs.getLong("category_id"), rs.getString("name"),
				rs.getBoolean("stock_tracked"), rs.getObject("stock_qty", Integer.class),
				rs.getObject("stock_min", Integer.class), rs.getInt("reserved"));
	}

	private static Movement mapMovement(ResultSet rs, int n) throws SQLException {
		return new Movement(rs.getLong("id"), rs.getTimestamp("created_at").toInstant(),
				rs.getObject("menu_item_id", Long.class), rs.getString("item_name"), rs.getString("kind"),
				rs.getInt("delta"), rs.getInt("stock_after"), rs.getObject("staff_id", Long.class), rs.getString("display_name"),
				rs.getString("note"), rs.getObject("order_id", Long.class), rs.getObject("order_line_id", Long.class));
	}

}
