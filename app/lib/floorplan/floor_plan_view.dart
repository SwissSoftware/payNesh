import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../menu/menu_browser.dart' show itemTextColor;
import 'floor_plan_models.dart';

/// One item on the plan: a table by id, a zone by group id, or a decoration
/// element by its index in [FloorPlanData.elements].
@immutable
sealed class PlanItemRef {
  const PlanItemRef();
}

final class TableRef extends PlanItemRef {
  const TableRef(this.id);
  final int id;

  @override
  bool operator ==(Object other) => other is TableRef && other.id == id;

  @override
  int get hashCode => Object.hash(TableRef, id);
}

final class ZoneRef extends PlanItemRef {
  const ZoneRef(this.groupId);
  final int groupId;

  @override
  bool operator ==(Object other) => other is ZoneRef && other.groupId == groupId;

  @override
  int get hashCode => Object.hash(ZoneRef, groupId);
}

final class ElementRef extends PlanItemRef {
  const ElementRef(this.index);
  final int index;

  @override
  bool operator ==(Object other) => other is ElementRef && other.index == index;

  @override
  int get hashCode => Object.hash(ElementRef, index);
}

/// Pixels per grid cell before scaling. The canvas is drawn at this size and
/// scaled to the screen, so texts keep their size relative to the cells.
const planCellSize = 40.0;

/// The plan drawn at [planCellSize] per cell (design D4): zones first, then
/// decoration, then tables. Widgets instead of a painter, so tables can be
/// found by key (`plan-table-<number>`) and are read out by number.
///
/// The editor passes [wrap] to add gestures and [selected] / [invalid] to
/// outline items; [showGrid] draws the cells.
class FloorPlanCanvas extends StatelessWidget {
  const FloorPlanCanvas({
    super.key,
    required this.plan,
    this.showGrid = false,
    this.selected,
    this.invalid,
    this.wrap,
  });

  final FloorPlanData plan;
  final bool showGrid;
  final PlanItemRef? selected;
  final PlanItemRef? invalid;
  final Widget Function(PlanItemRef ref, Widget child)? wrap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget item(PlanItemRef ref, PlanRect r, Widget child) {
      final outline = ref == invalid
          ? scheme.error
          : ref == selected
              ? scheme.primary
              : null;
      Widget content = child;
      if (outline != null) {
        content = DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(border: Border.all(color: outline, width: 3)),
          child: child,
        );
      }
      return Positioned(
        left: r.x * planCellSize,
        top: r.y * planCellSize,
        width: r.w * planCellSize,
        height: r.h * planCellSize,
        child: wrap == null ? content : wrap!(ref, content),
      );
    }

    return SizedBox(
      width: plan.width * planCellSize,
      height: plan.height * planCellSize,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            if (showGrid)
              Positioned.fill(
                child: CustomPaint(painter: _GridPainter(scheme.outlineVariant.withValues(alpha: 0.5))),
              ),
            for (final z in plan.zones)
              item(ZoneRef(z.groupId), z.rect, PlanZoneBox(zone: z, key: Key('plan-zone-${z.groupId}'))),
            for (final (i, e) in plan.elements.indexed)
              item(ElementRef(i), e.rect, PlanElementBox(element: e, key: Key('plan-element-$i'))),
            for (final t in plan.tables)
              item(TableRef(t.id), t.rect, PlanTableBox(table: t, key: Key('plan-table-${t.number}'))),
          ],
        ),
      ),
    );
  }
}

/// A table in its group color (design D3), round or rectangular, with its
/// number and, if set, its name. Inactive tables (editor only) are faded.
class PlanTableBox extends StatelessWidget {
  const PlanTableBox({super.key, required this.table});

  final PlanTable table;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = planGroupColor(table.groupId, scheme);
    final text = table.groupId == null ? scheme.onSurface : itemTextColor;
    final width = table.rect.w * planCellSize - 8;
    final box = Padding(
      padding: const EdgeInsets.all(3),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: color,
          shape: table.shape == PlanShape.round
              ? OvalBorder(side: BorderSide(color: text.withValues(alpha: 0.4)))
              : RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                  side: BorderSide(color: text.withValues(alpha: 0.4)),
                ),
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: width,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      table.number,
                      maxLines: 1,
                      style: TextStyle(color: text, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (table.name case final name? when name.isNotEmpty)
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: text, fontSize: 14),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      label: context.l10n.adminTablesTable(table.number),
      child: table.active ? box : Opacity(opacity: 0.4, child: box),
    );
  }
}

/// A group zone: translucent fill and border in the group color, name in
/// the top left corner.
class PlanZoneBox extends StatelessWidget {
  const PlanZoneBox({super.key, required this.zone});

  final PlanZone zone;

  @override
  Widget build(BuildContext context) {
    final color = planGroupColor(zone.groupId, Theme.of(context).colorScheme);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.45),
        border: Border.all(color: Color.lerp(color, Colors.black, 0.35)!, width: 2),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
          child: Text(
            zone.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: itemTextColor, fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

/// Decoration: a dark wall, a brown bar counter, an entrance with a door
/// icon, or a text label.
class PlanElementBox extends StatelessWidget {
  const PlanElementBox({super.key, required this.element});

  final PlanElement element;

  static const wallColor = Color(0xFF455A64);
  static const barColor = Color(0xFFBCAAA4);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = element.text;
    Widget label(Color color) => Text(
          text ?? '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: color, fontSize: 14),
        );
    return switch (element.kind) {
      PlanElementKind.wall => DecoratedBox(
          decoration: const BoxDecoration(color: wallColor),
          child: text == null ? const SizedBox.expand() : Center(child: label(Colors.white)),
        ),
      PlanElementKind.bar => DecoratedBox(
          decoration: BoxDecoration(
            color: barColor,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: const Color(0xFF6D4C41)),
          ),
          child: Center(child: text == null ? const SizedBox.shrink() : label(itemTextColor)),
        ),
      PlanElementKind.entrance => DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: scheme.primary, width: 2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.door_front_door_outlined, color: scheme.primary),
                  if (text != null) ...[const SizedBox(width: 4), label(scheme.primary)],
                ],
              ),
            ),
          ),
        ),
      PlanElementKind.label => Center(
          child: Text(
            text ?? '',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: scheme.onSurface, fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
    };
  }
}

/// The read-only plan (waiters, and admins on phones): fits the screen at
/// first and can be zoomed up to 4× and moved (spec floor-plan, "Floor plan
/// for waiters"). Tapping a table does nothing.
class FloorPlanView extends StatelessWidget {
  const FloorPlanView({super.key, required this.plan});

  final FloorPlanData plan;

  @override
  Widget build(BuildContext context) => InteractiveViewer(
        key: const Key('plan-viewer'),
        minScale: 1,
        maxScale: 4,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: FittedBox(child: FloorPlanCanvas(plan: plan)),
          ),
        ),
      );
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x <= size.width; x += planCellSize) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height; y += planCellSize) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.color != color;
}
