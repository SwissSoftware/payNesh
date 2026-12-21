package ch.paynesh.pos.floorplan;

import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import ch.paynesh.pos.common.ApiException;
import ch.paynesh.pos.common.ApiException.Text;
import ch.paynesh.pos.table.DiningTable;
import ch.paynesh.pos.table.TableGroup;
import ch.paynesh.pos.table.TableRepository;

/** Reads and replaces the floor plan (spec floor-plan, design D2). */
@Service
public class FloorPlanService {

	static final int MIN_SIZE = 10;

	static final int MAX_SIZE = 100;

	static final int MAX_TABLE_CELLS = 10;

	static final int MAX_TEXT = 40;

	private final FloorPlanRepository plans;

	private final TableRepository tables;

	public FloorPlanService(FloorPlanRepository plans, TableRepository tables) {
		this.plans = plans;
		this.tables = tables;
	}

	/** The plan for waiters: only active placed tables. */
	@Transactional(readOnly = true)
	public FloorPlan forWaiters() {
		return read(false);
	}

	/** The plan for the editor: inactive placed tables too. */
	@Transactional(readOnly = true)
	public FloorPlan forAdmin() {
		return read(true);
	}

	/**
	 * Replaces size, table placements, zones, and decoration at once, or changes nothing if anything is invalid. Field
	 * errors use paths such as {@code tables[3]} and name the table or group.
	 */
	@Transactional
	public FloorPlan save(FloorPlanUpdate update) {
		validate(update);
		plans.setSize(update.width(), update.height());
		plans.clearPlacements();
		for (var t : list(update.tables())) {
			plans.placeTable(t.id(), t.x(), t.y(), t.w(), t.h(), FloorPlan.Shape.valueOf(t.shape()));
		}
		for (var z : list(update.zones())) {
			plans.placeZone(z.groupId(), z.x(), z.y(), z.w(), z.h());
		}
		for (var e : list(update.elements())) {
			plans.insertElement(FloorPlan.Kind.valueOf(e.kind()), e.x(), e.y(), e.w(), e.h(), blankToNull(e.text()));
		}
		return forAdmin();
	}

	private FloorPlan read(boolean withInactive) {
		int[] size = plans.size();
		return new FloorPlan(size[0], size[1], plans.placedTables(withInactive), plans.zones(), plans.elements());
	}

	private void validate(FloorPlanUpdate u) {
		Map<String, Text> errors = new LinkedHashMap<>();
		boolean sizeOk = true;
		if (!inRange(u.width(), MIN_SIZE, MAX_SIZE)) {
			errors.put("width", new Text("validation.floorPlan.size", MIN_SIZE, MAX_SIZE));
			sizeOk = false;
		}
		if (!inRange(u.height(), MIN_SIZE, MAX_SIZE)) {
			errors.put("height", new Text("validation.floorPlan.size", MIN_SIZE, MAX_SIZE));
			sizeOk = false;
		}
		// Bounds can only be checked against a valid size; the size error is reported first.
		int width = sizeOk ? u.width() : Integer.MAX_VALUE;
		int height = sizeOk ? u.height() : Integer.MAX_VALUE;

		Map<Long, DiningTable> allTables = tables.findAll()
			.stream()
			.collect(Collectors.toMap(DiningTable::id, Function.identity()));
		Set<Long> seenTables = new HashSet<>();
		List<FloorPlanUpdate.TablePlacement> placedTables = list(u.tables());
		for (int i = 0; i < placedTables.size(); i++) {
			var t = placedTables.get(i);
			String field = "tables[" + i + "]";
			DiningTable table = t == null || t.id() == null ? null : allTables.get(t.id());
			if (table == null) {
				errors.put(field, new Text("validation.floorPlan.table.unknown"));
			}
			else if (!seenTables.add(table.id())) {
				errors.put(field, new Text("validation.floorPlan.table.duplicate", table.number()));
			}
			else if (!enumValue(FloorPlan.Shape.class, t.shape())) {
				errors.put(field, new Text("validation.floorPlan.table.shape", table.number()));
			}
			else if (!sizeIn(t.w(), t.h(), MAX_TABLE_CELLS, MAX_TABLE_CELLS)) {
				errors.put(field, new Text("validation.floorPlan.table.size", table.number(), MAX_TABLE_CELLS));
			}
			else if (!inside(t.x(), t.y(), t.w(), t.h(), width, height)) {
				errors.put(field, new Text("validation.floorPlan.table.outside", table.number()));
			}
		}

		Map<Long, TableGroup> groups = tables.findAllGroups()
			.stream()
			.collect(Collectors.toMap(TableGroup::id, Function.identity()));
		Set<Long> seenGroups = new HashSet<>();
		List<FloorPlanUpdate.ZonePlacement> zones = list(u.zones());
		for (int i = 0; i < zones.size(); i++) {
			var z = zones.get(i);
			String field = "zones[" + i + "]";
			TableGroup group = z == null || z.groupId() == null ? null : groups.get(z.groupId());
			if (group == null) {
				errors.put(field, new Text("validation.floorPlan.zone.unknown"));
			}
			else if (!seenGroups.add(group.id())) {
				errors.put(field, new Text("validation.floorPlan.zone.duplicate", group.name()));
			}
			else if (!sizeIn(z.w(), z.h(), width, height) || !inside(z.x(), z.y(), z.w(), z.h(), width, height)) {
				errors.put(field, new Text("validation.floorPlan.zone.outside", group.name()));
			}
		}

		List<FloorPlanUpdate.ElementPlacement> elements = list(u.elements());
		for (int i = 0; i < elements.size(); i++) {
			var e = elements.get(i);
			String field = "elements[" + i + "]";
			String text = e == null ? null : blankToNull(e.text());
			if (e == null || !enumValue(FloorPlan.Kind.class, e.kind())) {
				errors.put(field, new Text("validation.floorPlan.element.kind"));
			}
			else if (text != null && text.length() > MAX_TEXT) {
				errors.put(field, new Text("validation.floorPlan.element.textLength", MAX_TEXT));
			}
			else if (text == null && FloorPlan.Kind.LABEL.name().equals(e.kind())) {
				errors.put(field, new Text("validation.floorPlan.element.textRequired"));
			}
			else if (!sizeIn(e.w(), e.h(), width, height) || !inside(e.x(), e.y(), e.w(), e.h(), width, height)) {
				errors.put(field, new Text("validation.floorPlan.element.outside"));
			}
		}

		if (!errors.isEmpty()) {
			throw ApiException.validation(errors);
		}
	}

	private static boolean inRange(Integer v, int min, int max) {
		return v != null && v >= min && v <= max;
	}

	private static boolean sizeIn(Integer w, Integer h, int maxW, int maxH) {
		return inRange(w, 1, maxW) && inRange(h, 1, maxH);
	}

	/** Assumes w and h are set and positive. */
	private static boolean inside(Integer x, Integer y, Integer w, Integer h, int width, int height) {
		return x != null && y != null && x >= 0 && y >= 0 && (long) x + w <= width && (long) y + h <= height;
	}

	private static <E extends Enum<E>> boolean enumValue(Class<E> type, String value) {
		if (value == null) {
			return false;
		}
		for (E e : type.getEnumConstants()) {
			if (e.name().equals(value)) {
				return true;
			}
		}
		return false;
	}

	/** Keeps null entries, so that field error indexes match the request; they fail validation. */
	private static <T> List<T> list(List<T> l) {
		return l == null ? List.of() : l;
	}

	private static String blankToNull(String s) {
		return s == null || s.isBlank() ? null : s.trim();
	}

}
