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

	private static final String ITEM_COLUMNS = """
			mi.id, mi.category_id, mi.name, mi.stock_tracked, mi.stock_qty, mi.stock_min""";

	private final JdbcClient jdbc;

	public InventoryRepository(JdbcClient jdbc) {
		this.jdbc = jdbc;
	}

	/** The stock of one menu item. {@code stock} and {@code minStock} are only meaningful while tracked. */
	public record StockItem(long id, long categoryId, String name, boolean tracked, Integer stock, Integer minStock) {

		/** At or below the minimum stock (spec inventory, "Minimum stock warning"). */
		public boolean low() {
			return tracked && minStock != null && stock != null && stock <= minStock;
		}

	}

	/** A journal entry; {@code staffName} is the display name of who caused it. */
	public record Movement(long id, Instant createdAt, Long menuItemId, String itemName, String kind, int delta,
			int stockAfter, long staffId, String staffName, String note, Long orderId, Long orderLineId) {
	}

	/** One item locked until the transaction ends. */
	public Optional<StockItem> lock(long itemId) {
		return jdbc.sql("SELECT " + ITEM_COLUMNS + " FROM menu_item mi WHERE mi.id = ? FOR UPDATE")
			.param(itemId)
			.query(InventoryRepository::mapItem)
			.optional();
	}

	/** The tracked ones of {@code itemIds}, locked in id order so two sends cannot deadlock (design D2). */
	public List<StockItem> lockTracked(Collection<Long> itemIds) {
		if (itemIds.isEmpty()) {
			return List.of();
		}
		return jdbc.sql("SELECT " + ITEM_COLUMNS
				+ " FROM menu_item mi WHERE mi.id IN (:ids) AND mi.stock_tracked ORDER BY mi.id FOR UPDATE")
			.param("ids", itemIds)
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

	/** Ids of the tracked items with stock 0, the "sold out" items of the order screen. */
	public List<Long> findSoldOutIds() {
		return jdbc.sql("SELECT id FROM menu_item WHERE stock_tracked AND stock_qty = 0").query(Long.class).list();
	}

	public void update(long itemId, boolean tracked, Integer stock, Integer minStock) {
		jdbc.sql("UPDATE menu_item SET stock_tracked = ?, stock_qty = ?, stock_min = ? WHERE id = ?")
			.params(tracked, stock, minStock, itemId)
			.update();
	}

	public void updateStock(long itemId, int stock) {
		jdbc.sql("UPDATE menu_item SET stock_qty = ? WHERE id = ?").params(stock, itemId).update();
	}

	public void insertMovement(Instant at, StockItem item, String kind, int delta, int stockAfter, long staffId,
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
				FROM stock_movement m JOIN staff s ON s.id = m.staff_id
				WHERE m.created_at >= ? AND m.created_at < ? AND (CAST(? AS BIGINT) IS NULL OR m.menu_item_id = ?)
				ORDER BY m.created_at DESC, m.id DESC""")
			.params(Timestamp.from(from), Timestamp.from(to), itemId, itemId)
			.query(InventoryRepository::mapMovement)
			.list();
	}

	private static StockItem mapItem(ResultSet rs, int n) throws SQLException {
		return new StockItem(rs.getLong("id"), rs.getLong("category_id"), rs.getString("name"),
				rs.getBoolean("stock_tracked"), rs.getObject("stock_qty", Integer.class),
				rs.getObject("stock_min", Integer.class));
	}

	private static Movement mapMovement(ResultSet rs, int n) throws SQLException {
		return new Movement(rs.getLong("id"), rs.getTimestamp("created_at").toInstant(),
				rs.getObject("menu_item_id", Long.class), rs.getString("item_name"), rs.getString("kind"),
				rs.getInt("delta"), rs.getInt("stock_after"), rs.getLong("staff_id"), rs.getString("display_name"),
				rs.getString("note"), rs.getObject("order_id", Long.class), rs.getObject("order_line_id", Long.class));
	}

}
