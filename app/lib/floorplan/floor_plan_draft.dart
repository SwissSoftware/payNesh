import 'dart:math';

import 'package:flutter/foundation.dart';

import '../admin/tables_api.dart';
import 'floor_plan_models.dart';
import 'floor_plan_view.dart';

/// The admin's local copy of the plan while editing (design D5): every edit
/// changes only this copy and sets [dirty]; "Save" sends it as a whole.
/// Moves and resizes are clamped so items stay inside the plan.
class FloorPlanDraft extends ChangeNotifier {
  FloorPlanDraft([FloorPlanData plan = const FloorPlanData()]) {
    _load(plan);
  }

  late FloorPlanData _saved;
  late int _width;
  late int _height;
  late List<PlanTable> _tables;
  late List<PlanZone> _zones;
  late List<PlanElement> _elements;
  bool _dirty = false;

  /// Default sizes of newly placed items.
  static const tableSize = (w: 2, h: 2);
  static const zoneSize = (w: 6, h: 4);
  static const elementSizes = {
    PlanElementKind.wall: (w: 6, h: 1),
    PlanElementKind.bar: (w: 6, h: 1),
    PlanElementKind.entrance: (w: 2, h: 1),
    PlanElementKind.label: (w: 4, h: 1),
  };

  int get width => _width;
  int get height => _height;
  List<PlanTable> get tables => List.unmodifiable(_tables);
  List<PlanZone> get zones => List.unmodifiable(_zones);
  List<PlanElement> get elements => List.unmodifiable(_elements);

  /// Whether there are changes not saved yet.
  bool get dirty => _dirty;

  /// The plan as it would be saved.
  FloorPlanData get plan => FloorPlanData(
        width: _width,
        height: _height,
        tables: [..._tables],
        zones: [..._zones],
        elements: [..._elements],
      );

  /// The last loaded or saved plan.
  FloorPlanData get saved => _saved;

  /// Takes [plan] as the new saved state, after loading or saving; clears
  /// [dirty].
  void reset(FloorPlanData plan) {
    _load(plan);
    notifyListeners();
  }

  /// Drops all changes since the last load or save.
  void discard() => reset(_saved);

  void _load(FloorPlanData plan) {
    _saved = plan;
    _width = plan.width;
    _height = plan.height;
    _tables = [...plan.tables];
    _zones = [...plan.zones];
    _elements = [...plan.elements];
    _dirty = false;
  }

  void _changed() {
    _dirty = true;
    notifyListeners();
  }

  // --- size

  /// Sets the plan size within 10 to 100 cells. Items are not moved; items
  /// that no longer fit are rejected when saving, naming them.
  void setSize({int? width, int? height}) {
    final w = (width ?? _width).clamp(FloorPlanData.minSize, FloorPlanData.maxSize);
    final h = (height ?? _height).clamp(FloorPlanData.minSize, FloorPlanData.maxSize);
    if (w == _width && h == _height) return;
    _width = w;
    _height = h;
    _changed();
  }

  // --- tables

  bool isPlaced(int tableId) => _tables.any((t) => t.id == tableId);

  PlanTable? table(int id) => _tables.where((t) => t.id == id).firstOrNull;

  /// Places [table] with its top left corner at the cell [x], [y], or moves
  /// it there if it is placed already.
  void placeTable(TableData table, int x, int y) {
    if (isPlaced(table.id)) return moveTable(table.id, x, y);
    final size = _fit(tableSize.w, tableSize.h, FloorPlanData.maxTableCells, FloorPlanData.maxTableCells);
    _tables.add(PlanTable(
      id: table.id,
      number: table.number,
      name: table.name,
      groupId: table.groupId,
      active: table.active,
      rect: _clampPosition(PlanRect(x, y, size.w, size.h)),
    ));
    _changed();
  }

  void moveTable(int id, int x, int y) =>
      _updateTable(id, (t) => t.copyWith(rect: _clampPosition(t.rect.copyWith(x: x, y: y))));

  void resizeTable(int id, int w, int h) => _updateTable(
      id,
      (t) => t.copyWith(
          rect: _clampSize(t.rect, w, h, FloorPlanData.maxTableCells, FloorPlanData.maxTableCells)));

  void setShape(int id, PlanShape shape) => _updateTable(id, (t) => t.copyWith(shape: shape));

  void removeTable(int id) {
    final before = _tables.length;
    _tables.removeWhere((t) => t.id == id);
    if (_tables.length != before) _changed();
  }

  void _updateTable(int id, PlanTable Function(PlanTable) change) {
    final i = _tables.indexWhere((t) => t.id == id);
    if (i < 0) return;
    final next = change(_tables[i]);
    if (next.rect == _tables[i].rect && next.shape == _tables[i].shape) return;
    _tables[i] = next;
    _changed();
  }

  // --- zones

  bool hasZone(int groupId) => _zones.any((z) => z.groupId == groupId);

  PlanZone? zone(int groupId) => _zones.where((z) => z.groupId == groupId).firstOrNull;

  void placeZone(TableGroupData group, int x, int y) {
    if (hasZone(group.id)) return moveZone(group.id, x, y);
    final size = _fit(zoneSize.w, zoneSize.h, _width, _height);
    _zones.add(PlanZone(
      groupId: group.id,
      name: group.name,
      rect: _clampPosition(PlanRect(x, y, size.w, size.h)),
    ));
    _changed();
  }

  void moveZone(int groupId, int x, int y) =>
      _updateZone(groupId, (r) => _clampPosition(r.copyWith(x: x, y: y)));

  void resizeZone(int groupId, int w, int h) =>
      _updateZone(groupId, (r) => _clampSize(r, w, h, _width, _height));

  void removeZone(int groupId) {
    final before = _zones.length;
    _zones.removeWhere((z) => z.groupId == groupId);
    if (_zones.length != before) _changed();
  }

  void _updateZone(int groupId, PlanRect Function(PlanRect) change) {
    final i = _zones.indexWhere((z) => z.groupId == groupId);
    if (i < 0) return;
    final rect = change(_zones[i].rect);
    if (rect == _zones[i].rect) return;
    _zones[i] = _zones[i].copyWith(rect: rect);
    _changed();
  }

  // --- decoration

  /// Adds an element of [kind] at the cell [x], [y]; returns its index.
  int addElement(PlanElementKind kind, int x, int y, {String? text}) {
    final s = elementSizes[kind]!;
    final size = _fit(s.w, s.h, _width, _height);
    _elements.add(PlanElement(kind: kind, rect: _clampPosition(PlanRect(x, y, size.w, size.h)), text: text));
    _changed();
    return _elements.length - 1;
  }

  void moveElement(int index, int x, int y) =>
      _updateElement(index, (e) => e.copyWith(rect: _clampPosition(e.rect.copyWith(x: x, y: y))));

  void resizeElement(int index, int w, int h) =>
      _updateElement(index, (e) => e.copyWith(rect: _clampSize(e.rect, w, h, _width, _height)));

  /// At most 40 characters.
  void setElementText(int index, String text) {
    final t = text.length > FloorPlanData.maxText ? text.substring(0, FloorPlanData.maxText) : text;
    if (index < 0 || index >= _elements.length || _elements[index].text == t) return;
    final e = _elements[index];
    _elements[index] = PlanElement(kind: e.kind, rect: e.rect, text: t);
    _changed();
  }

  void removeElement(int index) {
    if (index < 0 || index >= _elements.length) return;
    _elements.removeAt(index);
    _changed();
  }

  void _updateElement(int index, PlanElement Function(PlanElement) change) {
    if (index < 0 || index >= _elements.length) return;
    final next = change(_elements[index]);
    if (next.rect == _elements[index].rect) return;
    _elements[index] = next;
    _changed();
  }

  // --- items in general

  /// The rectangle of [ref], or null if it is not on the plan.
  PlanRect? rectOf(PlanItemRef ref) => switch (ref) {
        TableRef(:final id) => table(id)?.rect,
        ZoneRef(:final groupId) => zone(groupId)?.rect,
        ElementRef(:final index) => index < _elements.length ? _elements[index].rect : null,
      };

  void move(PlanItemRef ref, int x, int y) => switch (ref) {
        TableRef(:final id) => moveTable(id, x, y),
        ZoneRef(:final groupId) => moveZone(groupId, x, y),
        ElementRef(:final index) => moveElement(index, x, y),
      };

  void resize(PlanItemRef ref, int w, int h) => switch (ref) {
        TableRef(:final id) => resizeTable(id, w, h),
        ZoneRef(:final groupId) => resizeZone(groupId, w, h),
        ElementRef(:final index) => resizeElement(index, w, h),
      };

  void remove(PlanItemRef ref) => switch (ref) {
        TableRef(:final id) => removeTable(id),
        ZoneRef(:final groupId) => removeZone(groupId),
        ElementRef(:final index) => removeElement(index),
      };

  /// The item a save field error such as `tables[3]` refers to, for [sent],
  /// the plan that was saved.
  static PlanItemRef? refOfField(String field, FloorPlanData sent) {
    final m = RegExp(r'^(tables|zones|elements)\[(\d+)\]$').firstMatch(field);
    if (m == null) return null;
    final i = int.parse(m.group(2)!);
    return switch (m.group(1)) {
      'tables' when i < sent.tables.length => TableRef(sent.tables[i].id),
      'zones' when i < sent.zones.length => ZoneRef(sent.zones[i].groupId),
      'elements' when i < sent.elements.length => ElementRef(i),
      _ => null,
    };
  }

  // --- clamping

  ({int w, int h}) _fit(int w, int h, int maxW, int maxH) =>
      (w: min(w, min(maxW, _width)), h: min(h, min(maxH, _height)));

  PlanRect _clampPosition(PlanRect r) => r.copyWith(
        x: r.x.clamp(0, max(0, _width - r.w)),
        y: r.y.clamp(0, max(0, _height - r.h)),
      );

  PlanRect _clampSize(PlanRect r, int w, int h, int maxW, int maxH) => r.copyWith(
        w: w.clamp(1, max(1, min(maxW, _width - r.x))),
        h: h.clamp(1, max(1, min(maxH, _height - r.y))),
      );
}
