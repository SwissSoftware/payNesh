import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../l10n/language.dart';
import '../settings/currency_scope.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'menu_models.dart';

/// Tile border colours, assigned to categories in menu order (spec menu-catalog, "Waiter menu view"). The first three
/// are the former food, drink, and service colours.
const categoryColors = [
  Color(0xFFE65100),
  Color(0xFF1565C0),
  Color(0xFF6A1B9A),
  Color(0xFF2E7D32),
  Color(0xFFC62828),
  Color(0xFF00838F),
  Color(0xFF6D4C41),
  Color(0xFFAD1457),
];

/// Fill colours of tiles without image, assigned to items in menu order so
/// neighbours differ (spec menu-catalog, "Compact coloured tiles without
/// image"). Light tints, each readable with [itemTextColor] (≥ 4.5:1).
///
/// Admins store an index into this list as an item's `fillColor`, so it is
/// append only: never reorder or remove entries (the backend's
/// `MenuAdminService.FILL_COLOR_COUNT` matches its length). The floor plan
/// PDF copies these colors in the backend's `FloorPlanColors.GROUPS`: keep
/// both lists in sync.
const itemFillColors = [
  Color(0xFFFFE0B2),
  Color(0xFFBBDEFB),
  Color(0xFFE1BEE7),
  Color(0xFFC8E6C9),
  Color(0xFFFFCDD2),
  Color(0xFFB2EBF2),
  Color(0xFFD7CCC8),
  Color(0xFFF8BBD0),
  Color(0xFFFFECB3),
  Color(0xFFC5CAE9),
];

/// The index into [itemFillColors] of each item, given all items of the
/// waiter menu (active only) in display order: the admin's choice, else by
/// position so neighbours differ. Unknown indexes (newer server) fall back to
/// the position. Shared by the waiter view and the menu admin so both show the
/// same colour (change mobile-menu-admin-tile-colors, design D7).
Map<int, int> fillIndexes(
  Iterable<({int id, int? fillColor})> itemsInMenuOrder,
) => {
  for (final (i, item) in itemsInMenuOrder.indexed)
    item.id: switch (item.fillColor) {
      final int chosen when chosen >= 0 && chosen < itemFillColors.length =>
        chosen,
      _ => i % itemFillColors.length,
    },
};

/// Text colour on [itemFillColors].
const itemTextColor = Colors.black87;

/// Image tiles for the active menu with a category filter. Order taking
/// (task 4.9) reuses this through [onItemTap].
class MenuBrowser extends StatefulWidget {
  const MenuBrowser({
    super.key,
    required this.categories,
    required this.imageUrl,
    this.onItemTap,
    this.forOrdering = false,
  });

  final List<MenuCategoryData> categories;
  final String Function(String path) imageUrl;
  final void Function(MenuItemData item)? onItemTap;

  /// On the order screen: image tiles show no price and prices read
  /// "4.50 CHF" (change denser-order-product-grid, design D1).
  final bool forOrdering;

  @override
  State<MenuBrowser> createState() => _MenuBrowserState();
}

class _MenuBrowserState extends State<MenuBrowser> {
  static const _columnsPreferenceKey = 'menu_products_per_row';

  int? _categoryId;
  int? _productsPerRow;
  bool _columnSelectionChanged = false;

  @override
  void initState() {
    super.initState();
    _restoreProductsPerRow();
  }

  Future<void> _restoreProductsPerRow() async {
    final stored = (await SharedPreferences.getInstance()).getInt(
      _columnsPreferenceKey,
    );
    if (!mounted ||
        _columnSelectionChanged ||
        stored == null ||
        stored < 1 ||
        stored > 4) {
      return;
    }
    setState(() => _productsPerRow = stored);
  }

  void _selectProductsPerRow(int? columns) {
    setState(() {
      _columnSelectionChanged = true;
      _productsPerRow = columns;
    });
    unawaited(_saveProductsPerRow(columns));
  }

  Future<void> _saveProductsPerRow(int? columns) async {
    final preferences = await SharedPreferences.getInstance();
    if (columns == null) {
      await preferences.remove(_columnsPreferenceKey);
    } else {
      await preferences.setInt(_columnsPreferenceKey, columns);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = widget.categories;
    if (categories.isEmpty) {
      return Center(child: Text(context.l10n.menuEmpty));
    }
    final selected = categories.where((c) => c.id == _categoryId).toList();
    final shown = selected.isEmpty ? categories : selected;
    final items = [for (final c in shown) ...c.items];
    // By the index in the full list, so a category keeps its colour when it is filtered.
    final colorOf = {
      for (final (i, c) in categories.indexed)
        c.id: categoryColors[i % categoryColors.length],
    };
    final colors = [
      for (final c in shown)
        for (final _ in c.items) colorOf[c.id]!,
    ];
    // By the position in the full menu, so an item keeps its fill when filtered.
    final fills = fillIndexes([
      for (final c in categories)
        for (final item in c.items) (id: item.id, fillColor: item.fillColor),
    ]);
    final fillOf = {
      for (final e in fills.entries) e.key: itemFillColors[e.value],
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The category chips, and at the end the products-per-row choice
        // behind a grid icon (change denser-order-product-grid, design D3).
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 8, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(_padding, 0, 4, 0),
                  child: Row(
                    children: [
                      _chip(context.l10n.menuAll, null),
                      for (final c in categories) _chip(c.name, c.id),
                    ],
                  ),
                ),
              ),
              PopupMenuButton<int>(
                key: const Key('menu-columns-selector'),
                icon: const Icon(Icons.grid_view),
                tooltip: context.l10n.menuProductsPerRow,
                initialValue: _productsPerRow ?? 0,
                onSelected: (value) =>
                    _selectProductsPerRow(value == 0 ? null : value),
                itemBuilder: (context) => [
                  for (final (label, value) in [
                    (context.l10n.menuAuto, 0),
                    ('1', 1),
                    ('2', 2),
                    ('3', 3),
                    ('4', 4),
                  ])
                    CheckedPopupMenuItem(
                      key: Key('menu-columns-option-$value'),
                      value: value,
                      checked: (_productsPerRow ?? 0) == value,
                      child: Text(label),
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          // Rows in display order: tall only where a row has an image, so
          // compact tiles take less space (change open-orders-per-table, design D6).
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth - 2 * _padding;
              // Auto keeps the column count of the former spacing (12 px
              // padding and gap), so tiles grow by the freed space (change
              // denser-order-product-grid, design D2).
              final columns =
                  _productsPerRow ??
                  max(
                    1,
                    ((constraints.maxWidth - 2 * _autoPadding) /
                            (_maxTileWidth + _autoGap))
                        .ceil(),
                  );
              final tileWidth = (width - _gap * (columns - 1)) / columns;
              final rows = (items.length / columns).ceil();
              return ListView.builder(
                key: const Key('menu-tiles'),
                padding: const EdgeInsets.all(_padding),
                itemCount: rows,
                itemBuilder: (context, row) {
                  final start = row * columns;
                  final end = min(start + columns, items.length);
                  final withImage = items
                      .sublist(start, end)
                      .any((i) => i.imageUrl != null);
                  final imageRowHeight = tileWidth / _imageAspectRatio;
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: row == rows - 1 ? 0 : _gap,
                    ),
                    child: SizedBox(
                      height: withImage
                          ? _productsPerRow == null
                                ? imageRowHeight
                                : imageRowHeight
                                      .clamp(
                                        _minFixedImageRowHeight,
                                        _maxFixedImageRowHeight,
                                      )
                                      .toDouble()
                          : compactTileHeight(
                              Theme.of(context).textTheme,
                              MediaQuery.textScalerOf(context),
                            ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: _gap,
                        children: [
                          for (var i = start; i < start + columns; i++)
                            Expanded(
                              child: i >= end
                                  ? const SizedBox.shrink()
                                  : MenuTile(
                                      item: items[i],
                                      color: colors[i],
                                      fill: fillOf[items[i].id],
                                      imageUrl: widget.imageUrl,
                                      forOrdering: widget.forOrdering,
                                      onTap: widget.onItemTap == null
                                          ? null
                                          : () => widget.onItemTap!(items[i]),
                                    ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  static const _padding = 8.0;
  static const _gap = 4.0;

  /// The former spacing, still used for the Auto column count (design D2).
  static const _autoPadding = 12.0;
  static const _autoGap = 12.0;
  static const _maxTileWidth = 180.0;
  static const _imageAspectRatio = 0.8;
  static const _minFixedImageRowHeight = 128.0;
  static const _maxFixedImageRowHeight = 280.0;

  Widget _chip(String label, int? id) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      key: Key('category-chip-${id ?? 'all'}'),
      label: Text(label),
      selected: _categoryId == id,
      onSelected: (_) => setState(() => _categoryId = id),
    ),
  );
}

/// Height of a row of tiles without image: two lines of name and the price,
/// following the text sizes, so the phone theme and a larger system text fit
/// (change phone-friendly-ui, design D4). 76 px with the regular theme.
double compactTileHeight(TextTheme text, TextScaler scaler) {
  double line(TextStyle? style) {
    final size = style?.fontSize ?? 14;
    return scaler.scale(size) * (style?.height ?? 1.43);
  }

  return (2 * line(text.titleSmall) +
          line(text.bodyMedium) +
          _compactTilePadding.vertical)
      .roundToDouble();
}

const _compactTilePadding = EdgeInsets.fromLTRB(10, 8, 8, 8);

/// An item's tile: the image with name and price below, or, without image, a
/// compact tile with name and price on the item's [fill] colour.
class MenuTile extends StatelessWidget {
  const MenuTile({
    super.key,
    required this.item,
    required this.imageUrl,
    this.color,
    this.fill,
    this.onTap,
    this.forOrdering = false,
  });

  final MenuItemData item;

  /// The border colour of the item's category; a neutral outline if null.
  final Color? color;

  /// The fill of the compact tile, from [itemFillColors].
  final Color? fill;
  final String Function(String path) imageUrl;
  final VoidCallback? onTap;

  /// On the order screen: no price on image tiles, and "4.50 CHF" on compact
  /// tiles (change denser-order-product-grid, design D1).
  final bool forOrdering;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final currency = CurrencyScope.of(context);
    final compact = item.imageUrl == null;
    final amount = forOrdering
        ? '${item.price} $currency'
        : '$currency ${item.price}';
    final duration = item.durationMin == null
        ? null
        : context.l10n.menuDuration('${item.durationMin}');
    // Image tiles on the order screen show only the duration, if any.
    final priceText = item.soldOut
        ? context.l10n.menuSoldOut
        : forOrdering && !compact
        ? duration
        : [amount, ?duration].join(' · ');
    final price = priceText == null
        ? null
        : Text(
            priceText,
            key: Key(item.soldOut ? 'menu-tile-sold-out-${item.id}' : 'menu-tile-price-${item.id}'),
            style: compact
                ? text.bodyMedium?.copyWith(color: itemTextColor)
                : text.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );
    final card = Card(
      key: Key('menu-tile-${item.id}'),
      margin: EdgeInsets.zero,
      color: compact ? fill ?? itemFillColors.first : null,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: color == null
            ? BorderSide(color: Theme.of(context).colorScheme.outlineVariant)
            : BorderSide(color: color!, width: 2),
      ),
      child: InkWell(
        onTap: item.soldOut ? null : onTap,
        child: compact
            ? Padding(
                padding: _compactTilePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        item.name,
                        style: text.titleSmall?.copyWith(color: itemTextColor),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    ?price,
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(
                          // Image URLs are content-addressed and cached by
                          // the browser and Flutter's image cache.
                          imageUrl(item.imageUrl!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              ItemPlaceholder(item: item),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: text.titleSmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        ?price,
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
    // Sold out: greyed out and not tappable (change add-optional-inventory,
    // design D6).
    return item.soldOut ? Opacity(opacity: 0.45, child: card) : card;
  }
}

/// Shown in the image area when an item's image cannot be loaded: a neutral
/// image icon, the same for every item (spec menu-catalog, "Image cannot be
/// loaded"). The tile shows the name below it, so it is not repeated here.
class ItemPlaceholder extends StatelessWidget {
  const ItemPlaceholder({super.key, required this.item});

  final MenuItemData item;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: Key('placeholder-${item.id}'),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.all(12),
      alignment: Alignment.center,
      child: FittedBox(
        child: Icon(
          Icons.image_outlined,
          size: 40,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
