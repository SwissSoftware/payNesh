package ch.paynesh.pos.menu;

import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.http.CacheControl;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.filter.ShallowEtagHeaderFilter;

import ch.paynesh.pos.common.Money;
import ch.paynesh.pos.common.VatRates;
import ch.paynesh.pos.inventory.InventoryService;
import ch.paynesh.pos.settings.Feature;
import ch.paynesh.pos.settings.SettingsService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.tags.Tag;

/** The menu as waiters see it: active items only, grouped by category, in display order. */
@RestController
@Tag(name = "Menu")
public class WaiterMenuController {

	private final MenuRepository menu;

	private final SettingsService settings;

	private final InventoryService inventory;

	public WaiterMenuController(MenuRepository menu, SettingsService settings, InventoryService inventory) {
		this.menu = menu;
		this.settings = settings;
		this.inventory = inventory;
	}

	/**
	 * {@code durationMin} is optional for any item; {@code vatRate} is a percentage such as "8.1". {@code soldOut} is
	 * true only while inventory is on and the item is tracked with stock 0 (change add-optional-inventory, design D5).
	 */
	public record MenuItemView(long id, String name, String price, String description,
			String imageUrl, Integer durationMin, String vatRate,
			@Schema(description = MenuAdminController.FILL_COLOR_DESCRIPTION) Integer fillColor,
			@Schema(description = "Tracked with stock 0 while inventory is on; cannot be ordered") boolean soldOut) {
	}

	public record MenuCategoryView(long id, String name, List<MenuItemView> items) {
	}

	public record MenuView(List<MenuCategoryView> categories) {
	}

	@GetMapping("/menu")
	@Operation(summary = "Active menu for order taking",
			description = "Supports ETag / If-None-Match: answers 304 when the menu has not changed.")
	public ResponseEntity<MenuView> menu() {
		// Food, drinks, and services are plain items offered side by side (spec menu-catalog, "Admin manages items").
		Map<Long, List<MenuItem>> byCategory = menu.findAllItems()
			.stream()
			.filter(MenuItem::active)
			.collect(Collectors.groupingBy(MenuItem::categoryId));
		Set<Long> soldOut = settings.enabled(Feature.INVENTORY) ? new HashSet<>(inventory.soldOutIds()) : Set.of();
		List<MenuCategoryView> categories = new ArrayList<>();
		for (Category c : menu.findAllCategories()) {
			List<MenuItemView> items = byCategory.getOrDefault(c.id(), List.of())
				.stream()
				.map(i -> new MenuItemView(i.id(), i.name(), Money.format(i.priceRappen()),
						i.description(), MenuAdminController.imageUrlFor(i.imageRef()), i.durationMin(),
						VatRates.format(i.vatRatePermille()), i.fillColor(), soldOut.contains(i.id())))
				.toList();
			if (!items.isEmpty()) {
				categories.add(new MenuCategoryView(c.id(), c.name(), items));
			}
		}
		return ResponseEntity.ok().cacheControl(CacheControl.noCache()).body(new MenuView(categories));
	}

	@Bean
	static FilterRegistrationBean<ShallowEtagHeaderFilter> menuEtagFilter() {
		var registration = new FilterRegistrationBean<>(new ShallowEtagHeaderFilter());
		registration.addUrlPatterns("/menu");
		return registration;
	}

}
