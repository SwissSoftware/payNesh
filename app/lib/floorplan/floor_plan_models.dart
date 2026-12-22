import 'package:flutter/material.dart';

import '../menu/menu_browser.dart' show itemFillColors;

/// Shape of a table on the floor plan.
enum PlanShape {
  round('ROUND'),
  rect('RECT');

  const PlanShape(this.code);
  final String code;

  static PlanShape parse(String? code) =>
      values.firstWhere((s) => s.code == code, orElse: () => rect);
}

/// Kind of a decoration element on the floor plan.
enum PlanElementKind {
  wall('WALL'),
  bar('BAR'),
  entrance('ENTRANCE'),
  label('LABEL');

  const PlanElementKind(this.code);
  final String code;

  /// Null for kinds a newer server may send; such elements are skipped.
  static PlanElementKind? parse(String? code) {
    for (final k in values) {
      if (k.code == code) return k;
    }
    return null;
  }
}

/// A rectangle on the plan in grid cells.
@immutable
class PlanRect {
  const PlanRect(this.x, this.y, this.w, this.h);

  final int x, y, w, h;

  PlanRect copyWith({int? x, int? y, int? w, int? h}) =>
      PlanRect(x ?? this.x, y ?? this.y, w ?? this.w, h ?? this.h);

  @override
  bool operator ==(Object other) =>
      other is PlanRect && other.x == x && other.y == y && other.w == w && other.h == h;

  @override
  int get hashCode => Object.hash(x, y, w, h);

  @override
  String toString() => 'PlanRect($x, $y, $w × $h)';
}

/// A placed table. [groupId] is null for tables without group; [active] is
/// always true on the waiter plan.
@immutable
class PlanTable {
  const PlanTable({
    required this.id,
    required this.number,
    this.name,
    this.groupId,
    this.active = true,
    required this.rect,
    this.shape = PlanShape.rect,
  });

  factory PlanTable.fromJson(Map<String, dynamic> json) => PlanTable(
        id: json['id'] as int,
        number: json['number'] as String,
        name: json['name'] as String?,
        groupId: json['groupId'] as int?,
        active: json['active'] as bool? ?? true,
        rect: _rect(json),
        shape: PlanShape.parse(json['shape'] as String?),
      );

  final int id;
  final String number;
  final String? name;
  final int? groupId;
  final bool active;
  final PlanRect rect;
  final PlanShape shape;

  PlanTable copyWith({PlanRect? rect, PlanShape? shape}) => PlanTable(
        id: id,
        number: number,
        name: name,
        groupId: groupId,
        active: active,
        rect: rect ?? this.rect,
        shape: shape ?? this.shape,
      );

  Map<String, dynamic> toSaveJson() => {'id': id, ..._rectJson(rect), 'shape': shape.code};
}

/// The zone of a table group, labeled with the group name.
@immutable
class PlanZone {
  const PlanZone({required this.groupId, required this.name, required this.rect});

  factory PlanZone.fromJson(Map<String, dynamic> json) => PlanZone(
        groupId: json['groupId'] as int,
        name: json['name'] as String,
        rect: _rect(json),
      );

  final int groupId;
  final String name;
  final PlanRect rect;

  PlanZone copyWith({PlanRect? rect}) =>
      PlanZone(groupId: groupId, name: name, rect: rect ?? this.rect);

  Map<String, dynamic> toSaveJson() => {'groupId': groupId, ..._rectJson(rect)};
}

/// Decoration: wall, bar counter, entrance, or text label.
@immutable
class PlanElement {
  const PlanElement({required this.kind, required this.rect, this.text});

  final PlanElementKind kind;
  final PlanRect rect;
  final String? text;

  PlanElement copyWith({PlanRect? rect, String? text}) =>
      PlanElement(kind: kind, rect: rect ?? this.rect, text: text ?? this.text);

  Map<String, dynamic> toSaveJson() => {
        'kind': kind.code,
        ..._rectJson(rect),
        'text': (text == null || text!.trim().isEmpty) ? null : text!.trim(),
      };
}

/// The venue's floor plan (change add-floor-plan): a grid of [width] ×
/// [height] cells with placed tables, group zones, and decoration.
@immutable
class FloorPlanData {
  const FloorPlanData({
    this.width = defaultWidth,
    this.height = defaultHeight,
    this.tables = const [],
    this.zones = const [],
    this.elements = const [],
  });

  factory FloorPlanData.fromJson(Map<String, dynamic> json) => FloorPlanData(
        width: json['width'] as int,
        height: json['height'] as int,
        tables: [
          for (final t in json['tables'] as List? ?? const [])
            PlanTable.fromJson(t as Map<String, dynamic>),
        ],
        zones: [
          for (final z in json['zones'] as List? ?? const [])
            PlanZone.fromJson(z as Map<String, dynamic>),
        ],
        elements: [
          for (final e in json['elements'] as List? ?? const [])
            if (PlanElementKind.parse((e as Map<String, dynamic>)['kind'] as String?)
                case final kind?)
              PlanElement(kind: kind, rect: _rect(e), text: e['text'] as String?),
        ],
      );

  static const defaultWidth = 30;
  static const defaultHeight = 20;
  static const minSize = 10;
  static const maxSize = 100;
  static const maxTableCells = 10;
  static const maxText = 40;

  final int width;
  final int height;
  final List<PlanTable> tables;
  final List<PlanZone> zones;
  final List<PlanElement> elements;

  /// Nothing placed yet.
  bool get isEmpty => tables.isEmpty && zones.isEmpty && elements.isEmpty;

  /// The body of `PUT /admin/floor-plan` (design D2).
  Map<String, dynamic> toSaveJson() => {
        'width': width,
        'height': height,
        'tables': [for (final t in tables) t.toSaveJson()],
        'zones': [for (final z in zones) z.toSaveJson()],
        'elements': [for (final e in elements) e.toSaveJson()],
      };
}

/// The color of a table group on the plan (design D3): stable by group id;
/// tables without group use the neutral [ColorScheme.surfaceContainerHighest].
Color planGroupColor(int? groupId, ColorScheme scheme) =>
    groupId == null ? scheme.surfaceContainerHighest : itemFillColors[groupId % itemFillColors.length];

PlanRect _rect(Map<String, dynamic> json) =>
    PlanRect(json['x'] as int, json['y'] as int, json['w'] as int, json['h'] as int);

Map<String, dynamic> _rectJson(PlanRect r) => {'x': r.x, 'y': r.y, 'w': r.w, 'h': r.h};
