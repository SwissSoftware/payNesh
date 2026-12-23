import 'dart:math';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../admin/tables_api.dart';
import '../api/api_client.dart';
import '../l10n/language.dart';
import 'floor_plan_api.dart';
import 'floor_plan_draft.dart';
import 'floor_plan_export.dart';
import 'floor_plan_models.dart';
import 'floor_plan_view.dart';

/// What can be dragged from the side panel onto the plan.
sealed class _PlanDrag {
  const _PlanDrag();
}

class _TableDrag extends _PlanDrag {
  const _TableDrag(this.table);
  final TableData table;
}

class _ZoneDrag extends _PlanDrag {
  const _ZoneDrag(this.group);
  final TableGroupData group;
}

class _ElementDrag extends _PlanDrag {
  const _ElementDrag(this.kind);
  final PlanElementKind kind;
}

/// The label of an element kind.
String planKindLabel(AppLocalizations l10n, PlanElementKind kind) => switch (kind) {
      PlanElementKind.wall => l10n.floorPlanKindWall,
      PlanElementKind.bar => l10n.floorPlanKindBar,
      PlanElementKind.entrance => l10n.floorPlanKindEntrance,
      PlanElementKind.label => l10n.floorPlanKindLabel,
    };

/// The admin plan editor for screens at least 720 px wide (spec floor-plan;
/// design D5): side panel with the plan size and the items to drag onto the
/// plan, the plan with grid, and the properties of the selected item. Edits
/// change [draft]; "Save" sends it as a whole.
class FloorPlanEditor extends StatefulWidget {
  const FloorPlanEditor({
    super.key,
    required this.api,
    required this.draft,
    required this.tables,
    required this.groups,
    required this.onReload,
  });

  final FloorPlanApi api;
  final FloorPlanDraft draft;

  /// All tables and groups (from the table list), for the not-placed tables
  /// and the groups without zone.
  final List<TableData> tables;
  final List<TableGroupData> groups;

  /// Loads the plan from the server again ("Discard").
  final Future<void> Function() onReload;

  @override
  State<FloorPlanEditor> createState() => _FloorPlanEditorState();
}

class _FloorPlanEditorState extends State<FloorPlanEditor> {
  final _canvasKey = GlobalKey();
  late final _width = TextEditingController(text: '${widget.draft.width}');
  late final _height = TextEditingController(text: '${widget.draft.height}');
  PlanItemRef? _selected;
  PlanItemRef? _invalid;
  double _zoom = 1;
  bool _saving = false;

  /// While an item is dragged on the plan: where the drag started (canvas
  /// pixels) and the item's rectangle then.
  Offset? _dragStart;
  PlanRect? _dragRect;

  FloorPlanDraft get _draft => widget.draft;

  @override
  void initState() {
    super.initState();
    _draft.addListener(_onDraft);
  }

  @override
  void didUpdateWidget(FloorPlanEditor old) {
    super.didUpdateWidget(old);
    if (old.draft != widget.draft) {
      old.draft.removeListener(_onDraft);
      widget.draft.addListener(_onDraft);
    }
  }

  @override
  void dispose() {
    _draft.removeListener(_onDraft);
    _width.dispose();
    _height.dispose();
    super.dispose();
  }

  void _onDraft() {
    // Keep the size fields in step after a reload, unless the admin types.
    if (int.tryParse(_width.text) != _draft.width) _width.text = '${_draft.width}';
    if (int.tryParse(_height.text) != _draft.height) _height.text = '${_draft.height}';
    if (_selected != null && _draft.rectOf(_selected!) == null) _selected = null;
    if (_invalid != null && _draft.rectOf(_invalid!) == null) _invalid = null;
    setState(() {});
  }

  void _select(PlanItemRef? ref) => setState(() => _selected = ref);

  /// The cell under the global position [global].
  ({int x, int y})? _cellAt(Offset global) {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return null;
    final local = box.globalToLocal(global);
    return (x: (local.dx / planCellSize).floor(), y: (local.dy / planCellSize).floor());
  }

  Offset? _canvasOffset(Offset global) {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.globalToLocal(global);
  }

  void _drop(_PlanDrag data, Offset global) {
    final cell = _cellAt(global);
    if (cell == null) return;
    final PlanItemRef ref;
    switch (data) {
      case _TableDrag(:final table):
        _draft.placeTable(table, cell.x, cell.y);
        ref = TableRef(table.id);
      case _ZoneDrag(:final group):
        _draft.placeZone(group, cell.x, cell.y);
        ref = ZoneRef(group.id);
      case _ElementDrag(:final kind):
        ref = ElementRef(_draft.addElement(kind, cell.x, cell.y));
    }
    _select(ref);
  }

  Future<void> _save() async {
    final sent = _draft.plan;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await widget.api.save(sent);
      _draft.reset(saved);
      if (mounted) {
        setState(() => _invalid = null);
        messenger.showSnackBar(SnackBar(content: Text(context.l10n.floorPlanSaved)));
      }
    } on ApiError catch (e) {
      if (!mounted) return;
      // The draft stays as it is; the first invalid item is selected and
      // outlined (spec floor-plan, "Invalid item keeps the plan").
      final invalid = e.fieldErrors.keys
          .map((f) => FloorPlanDraft.refOfField(f, sent))
          .whereType<PlanItemRef>()
          .firstOrNull;
      setState(() {
        _invalid = invalid;
        if (invalid != null) _selected = invalid;
      });
      final text = e.fieldErrors.isEmpty ? e.message : e.fieldErrors.values.join('\n');
      messenger.showSnackBar(SnackBar(content: Text(text, key: const Key('plan-save-error'))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // --- side panel

  Widget _draggable(_PlanDrag data, Widget tile, String label) => Draggable<_PlanDrag>(
        data: data,
        // Vertical drags scroll the panel; dragging sideways picks the item.
        affinity: Axis.horizontal,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(8),
          child: Padding(padding: const EdgeInsets.all(8), child: Text(label)),
        ),
        child: tile,
      );

  Widget _header(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall),
      );

  Widget _sizeField(String key, String label, TextEditingController controller,
          void Function(int) apply) =>
      Expanded(
        child: TextField(
          key: Key(key),
          controller: controller,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
          decoration: InputDecoration(
            labelText: label,
            errorText: switch (int.tryParse(controller.text)) {
              final v? when v >= FloorPlanData.minSize && v <= FloorPlanData.maxSize => null,
              _ => '${FloorPlanData.minSize}–${FloorPlanData.maxSize}',
            },
          ),
          onChanged: (text) {
            final v = int.tryParse(text);
            if (v != null && v >= FloorPlanData.minSize && v <= FloorPlanData.maxSize) apply(v);
            setState(() {});
          },
        ),
      );

  Widget _sidePanel() {
    final l10n = context.l10n;
    final notPlaced = [
      for (final t in widget.tables)
        if (!_draft.isPlaced(t.id)) t,
    ];
    final withoutZone = [
      for (final g in widget.groups)
        if (!_draft.hasZone(g.id)) g,
    ];
    return ListView(
      key: const Key('plan-side-panel'),
      children: [
        _header(l10n.floorPlanSize),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              _sizeField('plan-width', l10n.floorPlanWidth, _width, (v) => _draft.setSize(width: v)),
              const SizedBox(width: 12),
              _sizeField('plan-height', l10n.floorPlanHeight, _height, (v) => _draft.setSize(height: v)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Text(l10n.floorPlanDragHint, style: Theme.of(context).textTheme.bodySmall),
        ),
        _header(l10n.floorPlanNotPlaced),
        if (notPlaced.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(l10n.floorPlanAllPlaced, key: const Key('plan-all-placed')),
          ),
        for (final t in notPlaced)
          _draggable(
            _TableDrag(t),
            ListTile(
              key: Key('plan-unplaced-${t.number}'),
              dense: true,
              leading: const Icon(Icons.drag_indicator),
              title: Text(l10n.adminTablesTable(t.number)),
              subtitle: t.name == null && t.active
                  ? null
                  : Text([if (t.name != null) t.name!, if (!t.active) l10n.adminTablesInactive].join(' · ')),
            ),
            t.number,
          ),
        if (widget.groups.isNotEmpty) ...[
          _header(l10n.floorPlanZones),
          if (withoutZone.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(l10n.floorPlanAllZones),
            ),
          for (final g in withoutZone)
            _draggable(
              _ZoneDrag(g),
              ListTile(
                key: Key('plan-zone-source-${g.id}'),
                dense: true,
                leading: Icon(Icons.crop_square,
                    color: planGroupColor(g.id, Theme.of(context).colorScheme)),
                title: Text(g.name),
              ),
              g.name,
            ),
        ],
        _header(l10n.floorPlanDecoration),
        for (final kind in PlanElementKind.values)
          _draggable(
            _ElementDrag(kind),
            ListTile(
              key: Key('plan-add-${kind.name}'),
              dense: true,
              leading: Icon(switch (kind) {
                PlanElementKind.wall => Icons.horizontal_rule,
                PlanElementKind.bar => Icons.local_bar,
                PlanElementKind.entrance => Icons.door_front_door_outlined,
                PlanElementKind.label => Icons.text_fields,
              }),
              title: Text(planKindLabel(l10n, kind)),
            ),
            planKindLabel(l10n, kind),
          ),
        const SizedBox(height: 16),
      ],
    );
  }

  // --- canvas

  Widget _wrapItem(PlanItemRef ref, Widget child) {
    final selected = ref == _selected;
    return GestureDetector(
      key: _itemKey(ref),
      behavior: HitTestBehavior.opaque,
      // From the pointer-down position, so the item follows the pointer.
      dragStartBehavior: DragStartBehavior.down,
      onTap: () => _select(ref),
      onPanStart: selected
          ? (d) {
              _dragStart = _canvasOffset(d.globalPosition);
              _dragRect = _draft.rectOf(ref);
            }
          : null,
      onPanUpdate: selected
          ? (d) {
              final start = _dragStart, rect = _dragRect, now = _canvasOffset(d.globalPosition);
              if (start == null || rect == null || now == null) return;
              _draft.move(ref, rect.x + ((now.dx - start.dx) / planCellSize).round(),
                  rect.y + ((now.dy - start.dy) / planCellSize).round());
            }
          : null,
      onPanEnd: selected ? (_) => _dragStart = _dragRect = null : null,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: child),
          if (selected)
            Positioned(
              right: 0,
              bottom: 0,
              child: GestureDetector(
                key: const Key('plan-resize-handle'),
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                onPanStart: (d) {
                  _dragStart = _canvasOffset(d.globalPosition);
                  _dragRect = _draft.rectOf(ref);
                },
                onPanUpdate: (d) {
                  final start = _dragStart, rect = _dragRect, now = _canvasOffset(d.globalPosition);
                  if (start == null || rect == null || now == null) return;
                  _draft.resize(ref, rect.w + ((now.dx - start.dx) / planCellSize).round(),
                      rect.h + ((now.dy - start.dy) / planCellSize).round());
                },
                onPanEnd: (_) => _dragStart = _dragRect = null,
                child: Container(
                  width: 16,
                  height: 16,
                  color: Theme.of(context).colorScheme.primary,
                  child: Icon(Icons.open_in_full, size: 12, color: Theme.of(context).colorScheme.onPrimary),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static Key _itemKey(PlanItemRef ref) => switch (ref) {
        TableRef(:final id) => Key('plan-item-table-$id'),
        ZoneRef(:final groupId) => Key('plan-item-zone-$groupId'),
        ElementRef(:final index) => Key('plan-item-element-$index'),
      };

  Widget _canvas() => LayoutBuilder(
        builder: (context, constraints) {
          final plan = _draft.plan;
          final fullW = plan.width * planCellSize, fullH = plan.height * planCellSize;
          final fit = min(1.0, min((constraints.maxWidth - 16) / fullW, (constraints.maxHeight - 16) / fullH));
          final scale = max(0.05, fit) * _zoom;
          // While an item is selected, drags move it instead of scrolling.
          final physics = _selected == null ? null : const NeverScrollableScrollPhysics();
          return SingleChildScrollView(
            physics: physics,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: physics,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: SizedBox(
                  width: fullW * scale,
                  height: fullH * scale,
                  child: FittedBox(
                    child: DragTarget<_PlanDrag>(
                      onAcceptWithDetails: (d) => _drop(d.data, d.offset),
                      builder: (context, candidates, _) => GestureDetector(
                        onTap: () => _select(null),
                        child: FloorPlanCanvas(
                          key: _canvasKey,
                          plan: plan,
                          showGrid: true,
                          selected: _selected,
                          invalid: _invalid,
                          wrap: _wrapItem,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      );

  Widget _toolbar() {
    final l10n = context.l10n;
    final dirty = _draft.dirty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            key: const Key('plan-save'),
            onPressed: dirty && !_saving ? _save : null,
            icon: const Icon(Icons.save),
            label: Text(l10n.commonSave),
          ),
          TextButton.icon(
            key: const Key('plan-discard'),
            onPressed: dirty && !_saving
                ? () async {
                    setState(() => _invalid = null);
                    await widget.onReload();
                  }
                : null,
            icon: const Icon(Icons.undo),
            label: Text(l10n.floorPlanDiscard),
          ),
          // Exports the saved plan, so not while there are changes (change
          // export-floor-plan-pdf, design D6).
          if (!_draft.plan.isEmpty) FloorPlanExportButton(api: widget.api, saveFirst: dirty),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.zoom_in, semanticLabel: l10n.floorPlanZoom),
              SizedBox(
                width: 140,
                child: Slider(
                  key: const Key('plan-zoom'),
                  value: _zoom,
                  min: 1,
                  max: 4,
                  label: l10n.floorPlanZoom,
                  onChanged: (v) => setState(() => _zoom = v),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- properties

  Widget _stepper(String prop, String label, int value, void Function(int) set) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          key: Key('plan-$prop-dec'),
          tooltip: l10n.floorPlanDecrease(label),
          onPressed: () => set(value - 1),
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 32,
          child: Text('$value', key: Key('plan-$prop-value'), textAlign: TextAlign.center),
        ),
        IconButton(
          key: Key('plan-$prop-inc'),
          tooltip: l10n.floorPlanIncrease(label),
          onPressed: () => set(value + 1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }

  Widget _properties(PlanItemRef ref) {
    final l10n = context.l10n;
    final rect = _draft.rectOf(ref)!;
    final title = switch (ref) {
      TableRef(:final id) => l10n.adminTablesTable(_draft.table(id)!.number),
      ZoneRef(:final groupId) => l10n.floorPlanZoneOf(_draft.zone(groupId)!.name),
      ElementRef(:final index) => planKindLabel(l10n, _draft.elements[index].kind),
    };
    return KeyedSubtree(
      key: ValueKey(ref),
      child: ListView(
        key: const Key('plan-properties'),
        padding: const EdgeInsets.all(16),
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          if (ref case TableRef(:final id) when !_draft.table(id)!.active)
            Text(l10n.adminTablesInactive),
          const SizedBox(height: 8),
          _stepper('x', l10n.floorPlanColumn, rect.x, (v) => _draft.move(ref, v, rect.y)),
          _stepper('y', l10n.floorPlanRow, rect.y, (v) => _draft.move(ref, rect.x, v)),
          _stepper('w', l10n.floorPlanItemWidth, rect.w, (v) => _draft.resize(ref, v, rect.h)),
          _stepper('h', l10n.floorPlanItemHeight, rect.h, (v) => _draft.resize(ref, rect.w, v)),
          if (ref case TableRef(:final id)) ...[
            const SizedBox(height: 8),
            SegmentedButton<PlanShape>(
              segments: [
                ButtonSegment(
                  value: PlanShape.rect,
                  icon: const Icon(Icons.crop_landscape),
                  label: Text(l10n.floorPlanShapeRect, key: const Key('plan-shape-rect')),
                ),
                ButtonSegment(
                  value: PlanShape.round,
                  icon: const Icon(Icons.circle_outlined),
                  label: Text(l10n.floorPlanShapeRound, key: const Key('plan-shape-round')),
                ),
              ],
              selected: {_draft.table(id)!.shape},
              onSelectionChanged: (s) => _draft.setShape(id, s.single),
            ),
          ],
          if (ref case ElementRef(:final index)) ...[
            const SizedBox(height: 8),
            TextFormField(
              key: const Key('plan-text'),
              initialValue: _draft.elements[index].text ?? '',
              maxLength: FloorPlanData.maxText,
              decoration: InputDecoration(labelText: l10n.floorPlanText),
              onChanged: (v) => _draft.setElementText(index, v),
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('plan-remove'),
            onPressed: () {
              _draft.remove(ref);
              _select(null);
            },
            icon: const Icon(Icons.delete_outline),
            label: Text(l10n.floorPlanRemove),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = _selected;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: 260, child: _sidePanel()),
        const VerticalDivider(width: 1),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _toolbar(),
              Expanded(child: _canvas()),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        SizedBox(
          width: 240,
          child: selected == null
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(context.l10n.floorPlanSelectHint, key: const Key('plan-select-hint')),
                )
              : _properties(selected),
        ),
      ],
    );
  }
}
