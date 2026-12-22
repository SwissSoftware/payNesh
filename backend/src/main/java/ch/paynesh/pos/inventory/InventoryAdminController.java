package ch.paynesh.pos.inventory;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.http.ContentDisposition;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import ch.paynesh.pos.auth.AuthenticatedStaff;
import ch.paynesh.pos.common.ApiException;
import ch.paynesh.pos.inventory.InventoryRepository.Movement;
import ch.paynesh.pos.inventory.InventoryRepository.StockItem;
import ch.paynesh.pos.menu.Category;
import ch.paynesh.pos.menu.MenuRepository;
import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.settings.RequiresFeature;
import ch.paynesh.pos.settings.SettingsService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * The inventory for admins while the feature {@code inventory} is on (spec inventory; change add-optional-inventory,
 * design D5). {@code /admin/**} is admin only.
 */
@RestController
@RequestMapping("/admin/inventory")
@RequiresFeature(Feature.INVENTORY)
@Tag(name = "Admin: inventory")
public class InventoryAdminController {

	private final InventoryService service;

	static final String XLSX = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";

	private final MenuRepository menu;

	private final InventoryExcel excel;

	private final SettingsService settings;

	public InventoryAdminController(InventoryService service, MenuRepository menu, InventoryExcel excel,
			SettingsService settings) {
		this.service = service;
		this.menu = menu;
		this.excel = excel;
		this.settings = settings;
	}

	/**
	 * {@code stock} and {@code minStock} are null for untracked items. {@code reserved} is the quantity held by guest
	 * orders waiting for payment, {@code available} the stock minus it (change self-ordering, design D5).
	 */
	public record ItemView(long id, String name, boolean tracked, Integer stock, Integer minStock, boolean low,
			int reserved, Integer available) {

		static ItemView of(StockItem i) {
			return new ItemView(i.id(), i.name(), i.tracked(), i.tracked() ? i.stock() : null,
					i.tracked() ? i.minStock() : null, i.low(), i.tracked() ? i.reserved() : 0,
					i.tracked() ? i.available() : null);
		}

	}

	public record CategoryView(long id, String name, List<ItemView> items) {
	}

	/** {@code lowCount} is the number of items marked "low". */
	public record InventoryView(List<CategoryView> categories, int lowCount) {
	}

	/**
	 * {@code menuItemId} is null after the item was deleted; {@code orderId} is set for sales and cancellations,
	 * {@code orderLineId} for cancellations. {@code staffName} is null for sales of guest orders.
	 */
	public record MovementView(long id, Instant createdAt, Long menuItemId, String itemName,
			@Schema(allowableValues = { "start", "receipt", "count", "sale", "cancel" }) String kind, int delta,
			int stockAfter, String staffName, String note, Long orderId, Long orderLineId) {

		static MovementView of(Movement m) {
			return new MovementView(m.id(), m.createdAt(), m.menuItemId(), m.itemName(), m.kind(), m.delta(),
					m.stockAfter(), m.staffName(), m.note(), m.orderId(), m.orderLineId());
		}

	}

	public record MovementsView(LocalDate from, LocalDate to, List<MovementView> movements) {
	}

	/** Numbers are whole pieces; other values are rejected with a validation error. */
	public record TrackingRequest(Boolean tracked, BigDecimal stock, BigDecimal minStock) {
	}

	public record ReceiptRequest(BigDecimal qty, String note) {
	}

	public record CountRequest(BigDecimal stock, String reason) {
	}

	@GetMapping("/items")
	@Operation(summary = "All items by category with tracking, stock, minimum stock, and the low mark")
	public InventoryView items() {
		Map<Long, List<StockItem>> byCategory = service.items()
			.stream()
			.collect(Collectors.groupingBy(StockItem::categoryId));
		List<CategoryView> categories = new ArrayList<>();
		int low = 0;
		for (Category c : menu.findAllCategories()) {
			List<ItemView> items = byCategory.getOrDefault(c.id(), List.of()).stream().map(ItemView::of).toList();
			low += (int) items.stream().filter(ItemView::low).count();
			if (!items.isEmpty()) {
				categories.add(new CategoryView(c.id(), c.name(), items));
			}
		}
		return new InventoryView(categories, low);
	}

	@PutMapping("/items/{id}/tracking")
	@Operation(summary = "Turn stock tracking on or off, or change the minimum stock",
			description = "Turning tracking on needs a starting stock (0 to 99 999) and writes a start entry. On a "
					+ "tracked item only minStock is changed. Turning it off keeps the journal.")
	public ItemView tracking(@PathVariable long id, @RequestBody TrackingRequest r,
			@AuthenticationPrincipal AuthenticatedStaff staff) {
		if (r.tracked() == null) {
			throw ApiException.validation("tracked", "validation.required");
		}
		return ItemView.of(r.tracked() ? service.startTracking(id, r.stock(), r.minStock(), staff.id())
				: service.stopTracking(id));
	}

	@PostMapping("/items/{id}/receipts")
	@ResponseStatus(HttpStatus.CREATED)
	@Operation(summary = "Record a goods receipt", description = "qty 1 to 99 999; note optional, at most 140 characters")
	public ItemView receipt(@PathVariable long id, @RequestBody ReceiptRequest r,
			@AuthenticationPrincipal AuthenticatedStaff staff) {
		return ItemView.of(service.receipt(id, r.qty(), r.note(), staff.id()));
	}

	@PostMapping("/items/{id}/counts")
	@ResponseStatus(HttpStatus.CREATED)
	@Operation(summary = "Set the counted stock", description = "reason required, 1 to 140 characters")
	public ItemView count(@PathVariable long id, @RequestBody CountRequest r,
			@AuthenticationPrincipal AuthenticatedStaff staff) {
		return ItemView.of(service.count(id, r.stock(), r.reason(), staff.id()));
	}

	@GetMapping("/movements")
	@Operation(summary = "Journal entries of a period, newest first",
			description = "from and to are local dates and default to the current month; at most 366 days. itemId "
					+ "limits the journal to one item.")
	public MovementsView movements(
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to,
			@RequestParam(required = false) Long itemId) {
		var period = service.period(from, to);
		return new MovementsView(period.from(), period.to(),
				service.movements(period, itemId).stream().map(MovementView::of).toList());
	}

	@GetMapping(path = "/export.xlsx", produces = XLSX)
	@Operation(summary = "Inventory as Excel",
			description = "<prefix>_<from>_<to>.xlsx in the business language with two sheets: the stock list of all "
					+ "tracked items as of now, and the journal entries of the period. from and to default to the "
					+ "current month; at most 366 days.")
	public ResponseEntity<byte[]> export(
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate from,
			@RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE) LocalDate to) {
		var period = service.period(from, to);
		var language = settings.language();
		Map<Long, String> categories = menu.findAllCategories()
			.stream()
			.collect(Collectors.toMap(Category::id, Category::name));
		byte[] file = excel.write(service.items().stream().filter(StockItem::tracked).toList(), categories,
				service.movements(period, null), language);
		return ResponseEntity.ok()
			.contentType(MediaType.parseMediaType(XLSX))
			.header(HttpHeaders.CONTENT_DISPOSITION,
					ContentDisposition.attachment().filename(excel.fileName(period, language)).build().toString())
			.body(file);
	}

}
