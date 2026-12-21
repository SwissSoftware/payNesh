package ch.paynesh.pos.inventory;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.math.BigDecimal;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

import ch.paynesh.pos.common.ApiException;
import ch.paynesh.pos.inventory.InventoryRepository.Movement;
import ch.paynesh.pos.menu.MenuRepository;
import ch.paynesh.pos.staff.Role;
import ch.paynesh.pos.support.IntegrationTest;

/** Stock tracking, receipts, and counts (spec inventory; change add-optional-inventory, task 2.1). */
class InventoryServiceTest extends IntegrationTest {

	@Autowired
	InventoryService inventory;

	@Autowired
	MenuRepository menu;

	long boss;

	long cola;

	long haircut;

	@BeforeEach
	void setUp() {
		boss = createStaff("boss", Role.ADMIN, "1111");
		long drinks = menu.insertCategory("Drinks");
		cola = menu.insertItem(drinks, "Cola", 450, null, true, null, 81);
		haircut = menu.insertItem(drinks, "Haircut", 6000, null, true, 30, 81);
	}

	private static BigDecimal n(String value) {
		return new BigDecimal(value);
	}

	private Movement lastMovement() {
		return inventory.movements(inventory.period(null, null), cola).getFirst();
	}

	private static String field(ApiException ex, String field) {
		return ex.fieldErrors().get(field).key();
	}

	/** Scenario "Track a drink". */
	@Test
	void trackADrink() {
		var item = inventory.startTracking(cola, n("24"), null, boss);

		assertThat(item.tracked()).isTrue();
		assertThat(item.stock()).isEqualTo(24);
		Movement start = lastMovement();
		assertThat(start.kind()).isEqualTo("start");
		assertThat(start.delta()).isEqualTo(24);
		assertThat(start.stockAfter()).isEqualTo(24);
		assertThat(start.staffName()).isEqualTo("boss Display");
		assertThat(start.itemName()).isEqualTo("Cola");
	}

	/** Scenario "Tracking on without starting stock". */
	@Test
	void trackingOnWithoutStartingStockIsRejected() {
		assertThatThrownBy(() -> inventory.startTracking(cola, null, null, boss)).isInstanceOfSatisfying(
				ApiException.class, ex -> assertThat(field(ex, "stock")).isEqualTo("validation.stock.required"));
		assertThat(inventory.items()).filteredOn(i -> i.id() == cola).singleElement().satisfies(i -> {
			assertThat(i.tracked()).isFalse();
		});
	}

	/** Scenario "Tracking off": unlimited again, the journal stays. */
	@Test
	void trackingOff() {
		inventory.startTracking(cola, n("10"), n("2"), boss);

		var item = inventory.stopTracking(cola);

		assertThat(item.tracked()).isFalse();
		assertThat(item.low()).isFalse();
		assertThat(inventory.movements(inventory.period(null, null), cola)).hasSize(1);
		assertThat(inventory.soldOutIds()).isEmpty();
	}

	/** Turning tracking on again needs a new starting stock and writes a new start entry. */
	@Test
	void trackingOnAgainNeedsNewStart() {
		inventory.startTracking(cola, n("10"), null, boss);
		inventory.stopTracking(cola);

		assertThatThrownBy(() -> inventory.startTracking(cola, null, null, boss)).isInstanceOf(ApiException.class);
		inventory.startTracking(cola, n("3"), null, boss);

		assertThat(lastMovement().stockAfter()).isEqualTo(3);
		assertThat(inventory.movements(inventory.period(null, null), cola)).hasSize(2);
	}

	/** Scenario "Invalid stock rejected": -1, 2.5, and 100 000, for start, count, and minimum. */
	@Test
	void invalidStockIsRejected() {
		for (String bad : new String[] { "-1", "2.5", "100000" }) {
			assertThatThrownBy(() -> inventory.startTracking(cola, n(bad), null, boss))
				.isInstanceOfSatisfying(ApiException.class,
						ex -> assertThat(field(ex, "stock")).isEqualTo("validation.stock.range"));
			assertThatThrownBy(() -> inventory.startTracking(cola, n("5"), n(bad), boss))
				.isInstanceOfSatisfying(ApiException.class,
						ex -> assertThat(field(ex, "minStock")).isEqualTo("validation.stock.range"));
		}
		inventory.startTracking(cola, n("7"), null, boss);
		for (String bad : new String[] { "-1", "2.5", "100000" }) {
			assertThatThrownBy(() -> inventory.count(cola, n(bad), "Stocktaking", boss))
				.isInstanceOfSatisfying(ApiException.class,
						ex -> assertThat(field(ex, "stock")).isEqualTo("validation.stock.range"));
		}
		assertThat(inventory.startTracking(cola, null, null, boss).stock()).isEqualTo(7);
		assertThat(inventory.startTracking(cola, null, n("99999"), boss).minStock()).isEqualTo(99_999);
	}

	/** Scenario "Minimum stock optional". */
	@Test
	void minimumStockIsOptional() {
		var item = inventory.startTracking(cola, n("0"), null, boss);

		assertThat(item.tracked()).isTrue();
		assertThat(item.minStock()).isNull();
		assertThat(item.low()).isFalse();

		assertThat(inventory.setMinStock(cola, n("0")).low()).isTrue();
		assertThat(inventory.setMinStock(cola, null).low()).isFalse();
	}

	/** Scenario "Delivery arrives". */
	@Test
	void deliveryArrives() {
		inventory.startTracking(cola, n("4"), null, boss);

		var item = inventory.receipt(cola, n("24"), "Delivery Feldschlösschen", boss);

		assertThat(item.stock()).isEqualTo(28);
		Movement receipt = lastMovement();
		assertThat(receipt.kind()).isEqualTo("receipt");
		assertThat(receipt.delta()).isEqualTo(24);
		assertThat(receipt.stockAfter()).isEqualTo(28);
		assertThat(receipt.note()).isEqualTo("Delivery Feldschlösschen");
	}

	/** Receipts are 1 to 99 999 pieces, and the stock stays at most 99 999. */
	@Test
	void receiptBounds() {
		inventory.startTracking(cola, n("4"), null, boss);

		for (String bad : new String[] { "0", "-3", "1.5", "100000" }) {
			assertThatThrownBy(() -> inventory.receipt(cola, n(bad), null, boss))
				.isInstanceOfSatisfying(ApiException.class,
						ex -> assertThat(field(ex, "qty")).isEqualTo("validation.receipt.range"));
		}
		assertThatThrownBy(() -> inventory.receipt(cola, n("99999"), null, boss))
			.isInstanceOfSatisfying(ApiException.class,
					ex -> assertThat(field(ex, "qty")).isEqualTo("validation.receipt.overMax"));
		assertThatThrownBy(() -> inventory.receipt(cola, n("1"), "x".repeat(141), boss))
			.isInstanceOfSatisfying(ApiException.class,
					ex -> assertThat(field(ex, "note")).isEqualTo("validation.maxLength"));
		assertThat(inventory.receipt(cola, n("99995"), null, boss).stock()).isEqualTo(99_999);
	}

	/** Scenario "Receipt on an untracked item". */
	@Test
	void receiptOnUntrackedItemIsRejected() {
		assertThatThrownBy(() -> inventory.receipt(haircut, n("5"), null, boss)).isInstanceOfSatisfying(
				ApiException.class, ex -> assertThat(field(ex, "tracked")).isEqualTo("validation.stock.notTracked"));
		assertThat(inventory.movements(inventory.period(null, null), haircut)).isEmpty();
	}

	/** Scenario "Breakage". */
	@Test
	void breakage() {
		inventory.startTracking(cola, n("28"), null, boss);

		var item = inventory.count(cola, n("26"), "2 bottles broken", boss);

		assertThat(item.stock()).isEqualTo(26);
		Movement count = lastMovement();
		assertThat(count.kind()).isEqualTo("count");
		assertThat(count.delta()).isEqualTo(-2);
		assertThat(count.stockAfter()).isEqualTo(26);
		assertThat(count.note()).isEqualTo("2 bottles broken");
	}

	/** Scenario "Count without reason". */
	@Test
	void countWithoutReasonIsRejected() {
		inventory.startTracking(cola, n("28"), null, boss);

		for (String reason : new String[] { null, "", "   " }) {
			assertThatThrownBy(() -> inventory.count(cola, n("26"), reason, boss))
				.isInstanceOfSatisfying(ApiException.class,
						ex -> assertThat(field(ex, "reason")).isEqualTo("validation.required"));
		}
		assertThatThrownBy(() -> inventory.count(cola, n("26"), "x".repeat(141), boss))
			.isInstanceOf(ApiException.class);
		assertThat(inventory.startTracking(cola, null, null, boss).stock()).isEqualTo(28);
		assertThat(inventory.movements(inventory.period(null, null), cola)).hasSize(1);
	}

}
