package ch.paynesh.pos.guest;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.servlet.support.ServletUriComponentsBuilder;

import ch.paynesh.pos.common.ApiException;
import ch.paynesh.pos.common.Money;
import ch.paynesh.pos.inventory.InventoryService;
import ch.paynesh.pos.menu.Category;
import ch.paynesh.pos.menu.MenuAdminController;
import ch.paynesh.pos.menu.MenuItem;
import ch.paynesh.pos.menu.MenuRepository;
import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.settings.Language;
import ch.paynesh.pos.settings.Settings;
import ch.paynesh.pos.settings.SettingsService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.security.SecurityRequirements;
import io.swagger.v3.oas.annotations.tags.Tag;

/**
 * Public guest endpoints (spec self-ordering, "Guest ordering page", "Public endpoints are limited"; change
 * self-ordering, design D7). They answer only business name, logo, language, currency, {@code tables}, the table or
 * counter of a QR code, and the active menu; nothing about staff, other orders, customers, or other settings.
 */
@RestController
@RequestMapping("/guest")
@Tag(name = "Guest ordering")
@SecurityRequirements
public class GuestController {

	private final GuestEntryService entries;

	private final SettingsService settings;

	private final MenuRepository menu;

	private final InventoryService inventory;

	private final String businessCode;

	private final GuestOrderService orders;

	private final ch.paynesh.pos.order.OrderRepository orderRepository;

	private final ch.paynesh.pos.payment.PaymentRepository payments;

	private final GuestRepository guests;

	public GuestController(GuestEntryService entries, SettingsService settings, MenuRepository menu,
			InventoryService inventory, @Value("${pos.business-code:}") String businessCode,
			GuestOrderService orders, ch.paynesh.pos.order.OrderRepository orderRepository,
			ch.paynesh.pos.payment.PaymentRepository payments, GuestRepository guests) {
		this.orders = orders;
		this.orderRepository = orderRepository;
		this.payments = payments;
		this.guests = guests;
		this.entries = entries;
		this.settings = settings;
		this.menu = menu;
		this.inventory = inventory;
		this.businessCode = businessCode;
	}

	public record TableView(String number, String name) {
	}

	/**
	 * {@code state}: ok, not_available, invalid_code, scan_table_code, or order_with_staff. {@code table} is set for an
	 * active table's QR code; {@code counter} is true for ordering without tables (pickup at the counter).
	 */
	public record EntryView(String businessName, String logoUrl, Language language, String currency, boolean tables,
			@Schema(allowableValues = { "ok", "not_available", "invalid_code", "scan_table_code",
					"order_with_staff" }) String state,
			TableView table, boolean counter) {
	}

	/** {@code price} is in the installation's currency, e.g. "4.50"; sold-out items cannot be ordered. */
	public record GuestItemView(long id, String name, String description, String price, long priceRappen,
			String imageUrl, boolean soldOut) {
	}

	public record GuestCategoryView(long id, String name, List<GuestItemView> items) {
	}

	public record GuestMenuView(List<GuestCategoryView> categories) {
	}

	@GetMapping("/entry/{token}")
	@Operation(summary = "What a QR code allows",
			description = "Business name, logo, language, currency, whether tables are on, and the table or counter "
					+ "of the QR code token. Ordering is only possible while state is ok.")
	public ResponseEntity<EntryView> entry(@PathVariable String token) {
		GuestEntryService.Entry entry = entries.resolve(token);
		Settings s = settings.get();
		String name = s.businessName() != null && !s.businessName().isBlank() ? s.businessName() : businessCode;
		var table = entry.table() == null ? null : new TableView(entry.table().number(), entry.table().name());
		var view = new EntryView(name, s.logoRef() == null ? null : "/logos/" + s.logoRef(), s.language(),
				s.currency(), s.has(Feature.TABLES), entry.state().name().toLowerCase(), table,
				entry.ok() && entry.table() == null);
		return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(view);
	}

	@GetMapping("/menu")
	@Operation(summary = "The active menu for a QR code",
			description = "Active items with image, name and price by category in display order, with sold-out marks "
					+ "while inventory is on. 409 unless the entry's state is ok.")
	public ResponseEntity<GuestMenuView> menu(@RequestParam String entry) {
		requireOk(entries.resolve(entry));
		Map<Long, List<MenuItem>> byCategory = menu.findAllItems()
			.stream()
			.filter(MenuItem::active)
			.collect(Collectors.groupingBy(MenuItem::categoryId));
		Set<Long> soldOut = settings.enabled(Feature.INVENTORY) ? new HashSet<>(inventory.soldOutIds()) : Set.of();
		List<GuestCategoryView> categories = new ArrayList<>();
		for (Category c : menu.findAllCategories()) {
			List<GuestItemView> items = byCategory.getOrDefault(c.id(), List.of())
				.stream()
				.map(i -> new GuestItemView(i.id(), i.name(), i.description(), Money.format(i.priceRappen()),
						i.priceRappen(), MenuAdminController.imageUrlFor(i.imageRef()), soldOut.contains(i.id())))
				.toList();
			if (!items.isEmpty()) {
				categories.add(new GuestCategoryView(c.id(), c.name(), items));
			}
		}
		return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(new GuestMenuView(categories));
	}

	public record GuestLineRequest(Long menuItemId, Integer qty, String note) {
	}

	/** {@code entry} is the QR code token; {@code guestName} 1 to 40 characters. */
	public record SubmitRequest(String entry, String guestName, List<GuestLineRequest> lines) {
	}

	/** {@code guestKey} is the only key to the order's status; {@code paymentUrl} the provider's payment page. */
	public record SubmitView(String guestKey, String paymentUrl) {
	}

	@PostMapping("/orders")
	@Operation(summary = "Submit a cart and get the payment page",
			description = "Checks the QR code, the items, the printers, and the stock, saves an order waiting for "
					+ "payment (it is neither printed nor counted), reserves stock, and creates the payment. Send an "
					+ "Idempotency-Key header so a repeated submit answers the same order. 409 with state "
					+ "not_available while self-ordering cannot take orders; 409 with inactiveMenuItemIds or "
					+ "insufficientStock for items that are no longer available. Messages follow Accept-Language.")
	public ResponseEntity<SubmitView> submit(@RequestBody SubmitRequest r,
			@RequestHeader(name = "Idempotency-Key", required = false) String idempotencyKey) {
		String orderPage = ServletUriComponentsBuilder.fromCurrentRequestUri()
			.replacePath("/order/")
			.replaceQuery(null)
			.build()
			.toUriString();
		var lines = r.lines() == null ? List.<GuestOrderService.NewLine>of()
				: r.lines().stream().map(l -> l == null ? null
						: new GuestOrderService.NewLine(l.menuItemId(), l.qty(), l.note())).toList();
		var submitted = orders.submit(r.entry(), r.guestName(), lines, idempotencyKey, orderPage);
		return ResponseEntity.status(HttpStatus.CREATED)
			.cacheControl(CacheControl.noStore())
			.body(new SubmitView(submitted.guestKey(), submitted.paymentUrl()));
	}

	public record GuestOrderLineView(String name, int qty, String note, String total) {
	}

	/**
	 * The guest's confirmation: {@code status} is pending_payment, sent, expired, or voided; {@code time} the time of
	 * payment once sent, else of the submit; {@code tableNumber} is null for pickup at the counter ({@code counter});
	 * {@code paymentUrl} is only set while the order waits for payment.
	 */
	public record GuestOrderView(long orderNumber,
			@Schema(allowableValues = { "pending_payment", "sent", "expired", "voided" }) String status,
			String guestName, java.time.Instant time, String tableNumber, boolean counter,
			List<GuestOrderLineView> lines, String total, String currency, String paymentUrl) {
	}

	@GetMapping("/orders/{guestKey}")
	@Operation(summary = "The guest's order and its payment state",
			description = "Only the guest who submitted the order knows its key. While the order waits for payment, "
					+ "the payment status is asked from the provider first (the guest returned from the payment page). "
					+ "404 for unknown keys.")
	public ResponseEntity<GuestOrderView> order(@PathVariable String guestKey) {
		var ref = orders.forGuest(guestKey).orElseThrow(() -> ApiException.notFound("order"));
		var order = orderRepository.find(ref.id()).orElseThrow();
		var lines = orderRepository.findLines(ref.id());
		var payment = payments.findByOrder(ref.id()).orElse(null);
		boolean pending = ref.status() == ch.paynesh.pos.order.OrderStatus.PENDING_PAYMENT;
		var view = new GuestOrderView(ref.id(), ref.status().dbValue(), order.guestName(),
				order.sentAt() != null ? order.sentAt() : guests.createdAt(ref.id()), order.tableLabel(),
				order.tableLabel() == null,
				lines.stream()
					.map(l -> new GuestOrderLineView(l.name(), l.qty(), l.note(), Money.format(l.totalRappen())))
					.toList(),
				Money.format(ch.paynesh.pos.order.OrderLine.totalRappen(lines)),
				payment == null ? settings.get().currency() : payment.currency(),
				pending && payment != null ? payment.paymentUrl() : null);
		return ResponseEntity.ok().cacheControl(CacheControl.noStore()).body(view);
	}

	/** Rejects anything but an entry that allows ordering, with the reason as {@code state}. */
	static void requireOk(GuestEntryService.Entry entry) {
		if (!entry.ok()) {
			throw ApiException.conflict("error.guest." + switch (entry.state()) {
				case NOT_AVAILABLE -> "notAvailable";
				case SCAN_TABLE_CODE -> "scanTableCode";
				case ORDER_WITH_STAFF -> "orderWithStaff";
				default -> "invalidCode";
			}).with("state", entry.state().name().toLowerCase());
		}
	}

}
