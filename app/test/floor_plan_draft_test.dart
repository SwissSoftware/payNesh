import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/admin/tables_api.dart';
import 'package:paynesh_pos/floorplan/floor_plan_draft.dart';
import 'package:paynesh_pos/floorplan/floor_plan_models.dart';
import 'package:paynesh_pos/floorplan/floor_plan_view.dart';

/// The editor's local copy (change add-floor-plan, task 5.2).
void main() {
  final t12 = TableData(id: 1, number: '12', name: 'Window');
  final t1 = TableData(id: 2, number: 'T1', groupId: 7, active: false);
  final terrace = TableGroupData(id: 7, name: 'Terrace');

  FloorPlanDraft draft() => FloorPlanDraft();

  test('starts empty, 30 × 20, not dirty', () {
    final d = draft();
    expect(d.width, 30);
    expect(d.height, 20);
    expect(d.plan.isEmpty, isTrue);
    expect(d.dirty, isFalse);
  });

  test('place, move, resize, reshape, and remove a table', () {
    final d = draft()..placeTable(t12, 4, 2);
    expect(d.dirty, isTrue);
    expect(d.isPlaced(1), isTrue);
    expect(d.table(1)!.rect, const PlanRect(4, 2, 2, 2));
    expect(d.table(1)!.number, '12');
    d.placeTable(t1, 10, 10);
    expect(d.table(2)!.active, isFalse);
    expect(d.table(2)!.groupId, 7);

    d.moveTable(1, 10, 6);
    expect(d.table(1)!.rect, const PlanRect(10, 6, 2, 2));
    d.resizeTable(1, 2, 1);
    expect(d.table(1)!.rect, const PlanRect(10, 6, 2, 1));
    d.setShape(1, PlanShape.round);
    expect(d.table(1)!.shape, PlanShape.round);
    // Placing again only moves it.
    d.placeTable(t12, 0, 0);
    expect(d.tables.where((t) => t.id == 1), hasLength(1));
    expect(d.table(1)!.rect.x, 0);

    d.removeTable(1);
    expect(d.isPlaced(1), isFalse);
    expect(d.tables.map((t) => t.id), [2]);
  });

  test('moves and resizes stay inside the plan; tables at most 10 cells', () {
    final d = draft()..placeTable(t12, 29, 19);
    expect(d.table(1)!.rect, const PlanRect(28, 18, 2, 2));
    d.moveTable(1, -5, -5);
    expect(d.table(1)!.rect, const PlanRect(0, 0, 2, 2));
    d.resizeTable(1, 15, 0);
    expect(d.table(1)!.rect, const PlanRect(0, 0, 10, 1));
    d.moveTable(1, 25, 0);
    expect(d.table(1)!.rect.x, 20);
    d.resizeTable(1, 12, 1);
    expect(d.table(1)!.rect.w, 10);
  });

  test('add, move, resize, and remove a zone', () {
    final d = draft()..placeZone(terrace, 20, 0);
    expect(d.zone(7)!.rect, const PlanRect(20, 0, 6, 4));
    expect(d.zone(7)!.name, 'Terrace');
    d.resizeZone(7, 10, 10);
    expect(d.zone(7)!.rect, const PlanRect(20, 0, 10, 10));
    d.resizeZone(7, 50, 50);
    expect(d.zone(7)!.rect, const PlanRect(20, 0, 10, 20));
    d.moveZone(7, 25, 5);
    expect(d.zone(7)!.rect, const PlanRect(20, 0, 10, 20));
    d.placeZone(terrace, 0, 0);
    expect(d.zones, hasLength(1));
    d.removeZone(7);
    expect(d.hasZone(7), isFalse);
  });

  test('add, move, resize, label, and remove elements', () {
    final d = draft();
    final bar = d.addElement(PlanElementKind.bar, 0, 19);
    expect(d.elements[bar].rect, const PlanRect(0, 19, 6, 1));
    d.setElementText(bar, 'Bar');
    expect(d.elements[bar].text, 'Bar');
    d.setElementText(bar, 'x' * 50);
    expect(d.elements[bar].text, 'x' * 40);
    final wall = d.addElement(PlanElementKind.wall, 0, 0);
    d.resizeElement(wall, 30, 1);
    expect(d.elements[wall].rect, const PlanRect(0, 0, 30, 1));
    d.moveElement(wall, 5, 3);
    expect(d.elements[wall].rect, const PlanRect(0, 3, 30, 1));
    d.removeElement(bar);
    expect(d.elements.map((e) => e.kind), [PlanElementKind.wall]);
  });

  test('plan size stays within 10 to 100', () {
    final d = draft()..setSize(width: 40, height: 25);
    expect((d.width, d.height), (40, 25));
    d.setSize(width: 5, height: 500);
    expect((d.width, d.height), (10, 100));
  });

  test('the dirty flag resets after save and after discard', () {
    final d = draft()..placeTable(t12, 4, 2);
    expect(d.dirty, isTrue);
    final saved = d.plan;
    d.reset(saved);
    expect(d.dirty, isFalse);
    expect(d.isPlaced(1), isTrue);

    d
      ..moveTable(1, 10, 10)
      ..addElement(PlanElementKind.wall, 0, 0);
    expect(d.dirty, isTrue);
    d.discard();
    expect(d.dirty, isFalse);
    expect(d.table(1)!.rect.x, 4);
    expect(d.elements, isEmpty);
  });

  test('no-op edits do not make the draft dirty', () {
    final d = draft()..placeTable(t12, 4, 2);
    d.reset(d.plan);
    d
      ..moveTable(1, 4, 2)
      ..setShape(1, PlanShape.rect)
      ..setSize(width: 30)
      ..removeTable(99);
    expect(d.dirty, isFalse);
  });

  test('save field errors point to the item that was sent', () {
    final d = draft()
      ..placeTable(t12, 0, 0)
      ..placeTable(t1, 5, 5)
      ..placeZone(terrace, 10, 10)
      ..addElement(PlanElementKind.wall, 0, 0);
    final sent = d.plan;
    expect(FloorPlanDraft.refOfField('tables[1]', sent), const TableRef(2));
    expect(FloorPlanDraft.refOfField('zones[0]', sent), const ZoneRef(7));
    expect(FloorPlanDraft.refOfField('elements[0]', sent), const ElementRef(0));
    expect(FloorPlanDraft.refOfField('tables[5]', sent), isNull);
    expect(FloorPlanDraft.refOfField('width', sent), isNull);
  });
}
