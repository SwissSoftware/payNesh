package ch.paynesh.pos.guest;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

import ch.paynesh.pos.business.PerBusiness;
import ch.paynesh.pos.business.PerBusinessState;
import ch.paynesh.pos.common.ApiException;
import ch.paynesh.pos.common.Texts;
import ch.paynesh.pos.inventory.InventoryService;
import ch.paynesh.pos.menu.Category;
import ch.paynesh.pos.menu.MenuItem;
import ch.paynesh.pos.menu.MenuRepository;
import ch.paynesh.pos.order.Order;
import ch.paynesh.pos.order.OrderLine;
import ch.paynesh.pos.order.OrderRepository;
import ch.paynesh.pos.order.OrderRepository.GuestOrderRef;
import ch.paynesh.pos.order.OrderStatus;
import ch.paynesh.pos.order.TicketPrinting;
import ch.paynesh.pos.payment.PaymentProvider.PaymentMethod;
import ch.paynesh.pos.payment.PaymentProvider.PaymentRequest;
import ch.paynesh.pos.payment.PaymentProvider.PaymentStatus;
import ch.paynesh.pos.payment.PaymentProvider.ProviderPayment;
import ch.paynesh.pos.payment.PaymentProvider.ProviderSession;
import ch.paynesh.pos.payment.PaymentProvider.RedirectUrls;
import ch.paynesh.pos.payment.PaymentProviderException;
import ch.paynesh.pos.payment.PaymentRepository;
import ch.paynesh.pos.payment.PaymentRepository.Payment;
import ch.paynesh.pos.payment.PaymentSettingsService;
import ch.paynesh.pos.printing.PrintAvailability;
import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.settings.Settings;
import ch.paynesh.pos.settings.SettingsService;

/**
 * Guest orders from submit to sent or expired (spec self-ordering, online-payment; change self-ordering, design D2, D4,
 * D6, D12). A submit saves an order waiting for payment and creates the provider session; only a captured payment
 * confirmed by the provider makes the order sent and prints it, exactly once and without any further check.
 */
@Service
public class GuestOrderService {

	/** How long an order waits for payment; also the validity of the provider session (design D3, D12). */
	public static final Duration EXPIRY = Duration.ofMinutes(15);

	public static final int MAX_NAME = 40;

	private static final Logger log = LoggerFactory.getLogger(GuestOrderService.class);

	private final OrderRepository orders;

	private final MenuRepository menu;

	private final PaymentRepository payments;

	private final PaymentSettingsService paymentSettings;

	private final GuestEntryService entries;

	private final SettingsService settings;

	private final InventoryService inventory;

	private final PrintAvailability printAvailability;

	private final TicketPrinting printing;

	private final TransactionTemplate tx;

	private final Clock clock;

	private final Texts texts;

	public GuestOrderService(OrderRepository orders, MenuRepository menu, PaymentRepository payments,
			PaymentSettingsService paymentSettings, GuestEntryService entries, SettingsService settings,
			InventoryService inventory, PrintAvailability printAvailability, TicketPrinting printing,
			TransactionTemplate tx, Clock clock, Texts texts, PerBusinessState perBusiness) {
		this.returnFetches = perBusiness.create(java.util.concurrent.ConcurrentHashMap::new);
		this.orders = orders;
		this.menu = menu;
		this.payments = payments;
		this.paymentSettings = paymentSettings;
		this.entries = entries;
		this.settings = settings;
		this.inventory = inventory;
		this.printAvailability = printAvailability;
		this.printing = printing;
		this.tx = tx;
		this.clock = clock;
		this.texts = texts;
	}

	public record NewLine(Long menuItemId, Integer qty, String note) {
	}

	/** What a submit answers: the guest's key for the status and where to pay. */
	public record Submitted(String guestKey, String paymentUrl) {
	}

	private record Pending(long orderId, String guestKey, long amountRappen, String currency) {
	}

	// --- submit (design D6)

	/**
	 * Checks the cart, saves it as an order waiting for payment, and creates the payment. {@code orderPageUrl} is the
	 * guest page, e.g. {@code https://sonne.example/order/}, for the provider's redirects. A repeated
	 * {@code submitKey} answers the order of the first submit.
	 */
	public Submitted submit(String entryToken, String guestName, List<NewLine> lines, String submitKey,
			String orderPageUrl) {
		String key = submitKey == null || submitKey.isBlank() ? null : submitKey.trim();
		if (key != null && key.length() > 100) {
			throw ApiException.of(org.springframework.http.HttpStatus.BAD_REQUEST, "error.idempotency.keyLength",
					"Idempotency-Key");
		}
		String name = validate(guestName, lines);
		if (key != null) {
			var existing = orders.findGuestBySubmitKey(key);
			if (existing.isPresent()) {
				return repeated(existing.get());
			}
		}
		Pending pending;
		try {
			pending = tx.execute(s -> createPending(entryToken, name, lines, key));
		}
		catch (DuplicateKeyException ex) {
			// The same submit arrived twice at once; the other one saved the order.
			return repeated(orders.findGuestBySubmitKey(key).orElseThrow(() -> ex));
		}
		var configured = paymentSettings.configured().orElse(null);
		ProviderSession session;
		try {
			if (configured == null) {
				throw new PaymentProviderException("No payment provider configured", false);
			}
			String base = orderPageUrl + "?t=" + entryToken + "&o=" + pending.guestKey() + "&r=";
			session = configured.provider()
				.create(configured.credentials(),
						new PaymentRequest(Long.toString(pending.orderId()), pending.amountRappen(), pending.currency(),
								PaymentMethod.forCurrency(pending.currency()), EXPIRY,
								new RedirectUrls(base + "success", base + "failed", base + "cancel"),
								purpose(pending.orderId())));
		}
		catch (PaymentProviderException ex) {
			log.warn("Payment session for guest order {} failed: {}", pending.orderId(), ex.getMessage());
			tx.executeWithoutResult(s -> expire(pending.orderId()));
			throw notAvailable();
		}
		tx.executeWithoutResult(s -> payments.insert(pending.orderId(), configured.provider().key(),
				session.providerRef(), pending.amountRappen(), pending.currency(), session.paymentUrl(),
				clock.instant()));
		return new Submitted(pending.guestKey(), session.paymentUrl());
	}

	private Pending createPending(String entryToken, String name, List<NewLine> lines, String submitKey) {
		// Shared lock like a staff send: a feature change waits for this submit and the other way round.
		Set<Feature> features = settings.lockFeaturesForOrder();
		GuestEntryService.Entry entry = entries.resolve(entryToken);
		GuestController.requireOk(entry);
		Map<Long, MenuItem> items = new HashMap<>();
		List<MenuItem> inactive = new ArrayList<>();
		List<Long> deleted = new ArrayList<>();
		for (NewLine line : lines) {
			long id = line.menuItemId();
			if (deleted.contains(id) || items.containsKey(id)) {
				continue;
			}
			MenuItem item = menu.findItem(id).orElse(null);
			if (item == null) {
				deleted.add(id);
			}
			else {
				items.put(id, item);
				if (!item.active()) {
					inactive.add(item);
				}
			}
		}
		if (!inactive.isEmpty() || !deleted.isEmpty()) {
			String names = String.join(", ", inactive.stream().map(MenuItem::name).toList());
			List<Long> ids = new ArrayList<>(inactive.stream().map(MenuItem::id).toList());
			ids.addAll(deleted);
			ApiException ex = deleted.isEmpty() ? ApiException.conflict("error.order.itemsUnavailable", names)
					: inactive.isEmpty() ? ApiException.conflict("error.order.deletedItemsUnavailable")
							: ApiException.conflict("error.order.itemsAndDeletedUnavailable", names);
			throw ex.with("inactiveMenuItemIds", ids);
		}
		if (!printAvailability.offlinePrinters(items.keySet()).isEmpty()) {
			throw notAvailable();
		}
		InventoryService.Reservation reservation = null;
		if (features.contains(Feature.INVENTORY)) {
			Map<Long, Integer> qtyByItem = new LinkedHashMap<>();
			for (NewLine line : lines) {
				qtyByItem.merge(line.menuItemId(), line.qty(), Integer::sum);
			}
			reservation = inventory.reserve(qtyByItem);
		}
		Instant now = clock.instant();
		String guestKey = randomKey();
		String label = entry.table() == null ? null : entry.table().number();
		long orderId = orders.insertPending(label, name, guestKey, submitKey, now, now.plus(EXPIRY));
		long total = 0;
		for (NewLine line : lines) {
			MenuItem item = items.get(line.menuItemId());
			String category = menu.findCategory(item.categoryId()).map(Category::name).orElseThrow();
			orders.insertLine(orderId, item.id(), item.name(), category, item.priceRappen(), item.vatRatePermille(),
					line.qty(), blankToNull(line.note()));
			total += (long) line.qty() * item.priceRappen();
		}
		if (reservation != null) {
			inventory.hold(reservation, orderId);
		}
		if (total <= 0) {
			throw ApiException.validation("lines", "validation.guest.totalZero");
		}
		return new Pending(orderId, guestKey, total, settings.get().currency());
	}

	private Submitted repeated(GuestOrderRef order) {
		Payment payment = payments.findByOrder(order.id()).orElse(null);
		if (payment == null) {
			if (order.status() == OrderStatus.EXPIRED) {
				throw notAvailable();
			}
			throw ApiException.conflict("error.idempotency.inProgress");
		}
		return new Submitted(order.guestKey(), payment.paymentUrl());
	}

	private static String validate(String guestName, List<NewLine> lines) {
		Map<String, ApiException.Text> errors = new LinkedHashMap<>();
		String name = guestName == null ? "" : guestName.strip();
		if (name.isEmpty()) {
			errors.put("guestName", new ApiException.Text("validation.guest.nameRequired"));
		}
		else if (name.length() > MAX_NAME) {
			errors.put("guestName", new ApiException.Text("validation.maxLength", MAX_NAME));
		}
		if (lines == null || lines.isEmpty()) {
			errors.put("lines", new ApiException.Text("validation.order.noLines"));
		}
		else {
			for (NewLine line : lines) {
				if (line == null || line.menuItemId() == null || line.qty() == null || line.qty() < 1
						|| line.qty() > 99) {
					errors.put("lines", new ApiException.Text("validation.qty.range"));
				}
				else if (line.note() != null && line.note().strip().length() > 140) {
					errors.put("lines", new ApiException.Text("validation.note.maxLength"));
				}
			}
		}
		if (!errors.isEmpty()) {
			throw ApiException.validation(errors);
		}
		return name;
	}

	// --- capture (design D2)

	/**
	 * Makes a guest order sent when {@code payment} is a capture of its full total in its currency; prints its tickets
	 * and turns its reservation into a sale. Runs in one transaction under the order lock and does nothing for an
	 * order that is already sent or voided, so repeated notifications print once. Never re-checks items, tables, or
	 * features: a paid order is always accepted, also after it expired. Returns whether the order became sent now.
	 */
	public boolean confirmPaid(long orderId, ProviderPayment payment) {
		Boolean sent = tx.execute(s -> {
			GuestOrderRef order = orders.lockGuest(orderId).orElse(null);
			if (order == null || order.status().visible()) {
				return false;
			}
			Payment stored = payments.findByOrder(orderId).orElse(null);
			if (stored == null || !stored.providerRef().equals(payment.providerRef())) {
				return false;
			}
			Instant now = clock.instant();
			if (payment.status() != PaymentStatus.CAPTURED) {
				if (payment.status() != stored.status()) {
					payments.updateStatus(stored.id(), payment.status(), now);
				}
				// A cancelled or failed payment releases the stock at once, so the guest can pay again; a capture
				// that still arrives is accepted like any late capture (design D2).
				if (payment.status() != PaymentStatus.OPEN && order.status() == OrderStatus.PENDING_PAYMENT) {
					expire(orderId);
				}
				return false;
			}
			if (payment.amountRappen() != stored.amountRappen() || !stored.currency().equals(payment.currency())) {
				log.error("Payment {} of guest order {} was captured with {} {} but the order total is {} {}; the "
						+ "order is not sent. Check the payment in the provider's dashboard.", payment.providerRef(),
						orderId, payment.amountRappen(), payment.currency(), stored.amountRappen(), stored.currency());
				return false;
			}
			orders.markSent(orderId, now);
			payments.updateStatus(stored.id(), PaymentStatus.CAPTURED, now);
			// The feature lock is only read here, never a gate (design D2).
			Map<Long, Integer> qtyByItem = new LinkedHashMap<>();
			for (OrderLine line : orders.findLines(orderId)) {
				qtyByItem.merge(line.menuItemId(), line.qty(), Integer::sum);
			}
			if (settings.lockFeaturesForOrder().contains(Feature.INVENTORY)) {
				var language = settings.language();
				inventory.captureReservation(orderId, qtyByItem,
						ordered -> texts.get(language, "inventory.note.guestOrderClamped", ordered));
			}
			else {
				inventory.releaseReservation(orderId);
			}
			Order sentOrder = orders.find(orderId).orElseThrow();
			printing.orderSent(sentOrder, orders.findLines(orderId));
			log.info("Guest order {} paid ({} {}) and sent", orderId, payment.amountRappen(), payment.currency());
			return true;
		});
		return Boolean.TRUE.equals(sent);
	}

	/**
	 * Asks the provider for the payment of a pending order and confirms it if captured (design D4). Provider errors
	 * change nothing. Returns whether the order became sent now.
	 */
	public boolean refresh(long orderId) {
		Payment payment = payments.findByOrder(orderId).orElse(null);
		var configured = paymentSettings.configured().orElse(null);
		if (payment == null || configured == null || !payment.provider().equals(configured.provider().key())) {
			return false;
		}
		try {
			return confirmPaid(orderId, configured.provider().fetch(configured.credentials(), payment.providerRef()));
		}
		catch (PaymentProviderException ex) {
			log.warn("Payment status of guest order {} could not be fetched: {}", orderId, ex.getMessage());
			return false;
		}
	}

	/** Refreshes the order of a provider reference from a notification; unknown references change nothing. */
	public boolean notified(String provider, String providerRef) {
		return payments.findByProviderRef(provider, providerRef).map(p -> refresh(p.orderId())).orElse(false);
	}

	/**
	 * Refreshes a pending order named by the reference id of a notification. Only the order's own stored payment is
	 * fetched, so a forged reference can do no more than trigger a status check.
	 */
	public boolean notifiedReference(String provider, long orderId) {
		return payments.findByOrder(orderId)
			.filter(p -> p.provider().equals(provider))
			.map(p -> refresh(orderId))
			.orElse(false);
	}

	/** At most one provider fetch per order in this interval when the guest page polls (design D4). */
	static final java.time.Duration RETURN_FETCH_INTERVAL = java.time.Duration.ofSeconds(5);

	/** Last provider fetch per order id, per business (change share-hosted-backend, design D6). */
	private final PerBusiness<java.util.concurrent.ConcurrentHashMap<Long, Instant>> returnFetches;

	/**
	 * The guest's view of the order of {@code guestKey}, after asking the provider while it waits for payment (the
	 * guest returned from the payment page, design D4).
	 */
	public java.util.Optional<GuestOrderRef> forGuest(String guestKey) {
		if (guestKey == null || guestKey.length() > 64) {
			return java.util.Optional.empty();
		}
		var order = orders.findGuestByKey(guestKey);
		if (order.isPresent() && order.get().status() == OrderStatus.PENDING_PAYMENT) {
			Instant now = clock.instant();
			var fetches = returnFetches.get();
			Instant last = fetches.get(order.get().id());
			if (last == null || !now.isBefore(last.plus(RETURN_FETCH_INTERVAL))) {
				fetches.put(order.get().id(), now);
				fetches.entrySet().removeIf(e -> e.getValue().isBefore(now.minus(EXPIRY)));
				refresh(order.get().id());
				return orders.findGuestByKey(guestKey);
			}
		}
		return order;
	}

	// --- expiry (design D12)

	/** Expires a pending order and releases its reservation; the caller runs it in a transaction. */
	void expire(long orderId) {
		GuestOrderRef order = orders.lockGuest(orderId).orElse(null);
		if (order == null || order.status() != OrderStatus.PENDING_PAYMENT) {
			return;
		}
		orders.markExpired(orderId);
		inventory.releaseReservation(orderId);
	}

	/** Expires every pending order whose time ran out; returns how many. */
	public int expireDue() {
		int count = 0;
		for (long id : orders.findExpiredPending(clock.instant())) {
			tx.executeWithoutResult(s -> expire(id));
			count++;
		}
		return count;
	}

	// --- helpers

	private String purpose(long orderId) {
		Settings s = settings.get();
		String order = texts.get(s.language(), "guest.payment.purpose", orderId);
		return s.businessName() == null ? order : s.businessName() + ", " + order;
	}

	static ApiException notAvailable() {
		return ApiException.conflict("error.guest.notAvailable").with("state", "not_available");
	}

	static String randomKey() {
		return ch.paynesh.pos.common.RandomTokens.next();
	}

	private static String blankToNull(String s) {
		return s == null || s.isBlank() ? null : s.strip();
	}

}
