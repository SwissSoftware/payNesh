import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/api/api_client.dart';
import 'package:paynesh_pos/auth/token_store.dart';
import 'package:paynesh_pos/l10n/language.dart';
import 'package:paynesh_pos/menu/menu_api.dart';
import 'package:paynesh_pos/menu/menu_browser.dart';
import 'package:paynesh_pos/menu/menu_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/app_harness.dart';
import 'support/fake_backend.dart';
import 'support/menu_columns.dart';
import 'support/phone.dart';

Future<AppHarness> openMenu(
  WidgetTester tester,
  void Function(FakeBackend) seed, {
  Size? size,
}) async {
  final app = AppHarness(tester);
  app.backend.addStaff('anna', 'waiter', '4711', displayName: 'Anna');
  seed(app.backend);
  await app.start();
  if (size != null) tester.view.physicalSize = size;
  await app.login('anna', '4711');
  await tester.tap(find.text('Menu'));
  await tester.pumpAndSettle();
  return app;
}

List<MenuCategoryData> testMenu({bool withImage = false}) => [
  MenuCategoryData(
    id: 1,
    name: 'Drinks',
    items: [
      for (var i = 0; i < 8; i++)
        MenuItemData(
          id: i + 1,
          name: 'Item ${i + 1}',
          price: '4.50',
          imageUrl: withImage ? '/images/item.webp' : null,
        ),
    ],
  ),
];

Future<void> pumpMenuBrowser(WidgetTester tester, List<MenuCategoryData> categories) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MenuBrowser(categories: categories, imageUrl: (path) => 'http://backend$path'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// The expected height of a compact tile for the theme and text scale it is shown with.
double expectedCompactHeight(WidgetTester tester, int id) {
  final context = tester.element(find.byKey(Key('menu-tile-$id')));
  return compactTileHeight(Theme.of(context).textTheme, MediaQuery.textScalerOf(context));
}

void main() {
  testWidgets('shows active items as tiles with name and price', (tester) async {
    late int cola, tiramisu;
    await openMenu(tester, (b) {
      final drinks = b.addCategory('Drinks');
      cola = b.addItem(drinks, 'Cola', '4.50');
      tiramisu = b.addItem(drinks, 'Tiramisu', '9.00', active: false);
    });

    expect(find.byKey(Key('menu-tile-$cola')), findsOneWidget);
    expect(find.text('CHF 4.50'), findsOneWidget);
    expect(find.byKey(Key('menu-tile-$tiramisu')), findsNothing);
  });

  Color fillOf(WidgetTester tester, int id) =>
      tester.widget<Card>(find.byKey(Key('menu-tile-$id'))).color!;

  Color borderOf(WidgetTester tester, int id) =>
      ((tester.widget<Card>(find.byKey(Key('menu-tile-$id'))).shape as RoundedRectangleBorder).side)
          .color;

  testWidgets('items without image get a compact tile with name and price, no placeholder', (
    tester,
  ) async {
    // Spec menu-catalog, "Item without image".
    late int cola, pizza;
    await openMenu(tester, (b) {
      final c = b.addCategory('Mixed');
      cola = b.addItem(c, 'Cola', '4.50');
      pizza = b.addItem(c, 'Margherita', '18.00');
    });

    for (final id in [cola, pizza]) {
      expect(find.byKey(Key('placeholder-$id')), findsNothing);
      expect(
        tester.getSize(find.byKey(Key('menu-tile-$id'))).height,
        expectedCompactHeight(tester, id),
      );
      // Unchanged on wide screens (change phone-friendly-ui).
      expect(tester.getSize(find.byKey(Key('menu-tile-$id'))).height, 76);
    }
    expect(
      find.descendant(of: find.byKey(Key('menu-tile-$cola')), matching: find.text('Cola')),
      findsOneWidget,
    );
    expect(find.text('CHF 4.50'), findsOneWidget);
    expect(find.byIcon(Icons.image_outlined), findsNothing);
  });

  testWidgets('compact tiles are lower than image tiles, so more of them fit', (tester) async {
    // Spec menu-catalog, "Compact tiles without image".
    late List<int> drinks;
    late int pizza;
    await openMenu(tester, size: const Size(400, 800), (b) {
      final soft = b.addCategory('Soft drinks');
      drinks = [
        for (final name in ['Cola', 'Fanta', 'Sprite', 'Water']) b.addItem(soft, name, '4.50'),
      ];
      pizza = b.addItem(b.addCategory('Pizza'), 'Margherita', '18.00', imageUrl: '/images/m.webp');
    });

    final imageHeight = tester.getSize(find.byKey(Key('menu-tile-$pizza'))).height;
    for (final id in drinks) {
      final tile = tester.getRect(find.byKey(Key('menu-tile-$id')));
      expect(tile.height, lessThan(imageHeight / 2));
      expect(tile.bottom, lessThan(800), reason: 'all soft drinks fit on the screen');
    }
    // Strict display order: left to right, then the next row.
    final cola = tester.getRect(find.byKey(Key('menu-tile-${drinks[0]}')));
    final fanta = tester.getRect(find.byKey(Key('menu-tile-${drinks[1]}')));
    final sprite = tester.getRect(find.byKey(Key('menu-tile-${drinks[2]}')));
    expect(fanta.top, cola.top);
    expect(fanta.left, greaterThan(cola.left));
    expect(sprite.top, greaterThan(cola.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('waiter can choose one through four products per row and return to Auto', (
    tester,
  ) async {
    late List<int> items;
    await openMenu(tester, size: const Size(400, 800), (b) {
      final drinks = b.addCategory('Drinks');
      items = [for (var i = 1; i <= 8; i++) b.addItem(drinks, 'Item $i', '4.50')];
    });

    expect(find.byKey(const Key('menu-columns-selector')), findsOneWidget);
    for (final columns in [1, 2, 3, 4]) {
      await selectColumns(tester, columns);
      final first = tester.getRect(find.byKey(Key('menu-tile-${items.first}')));
      for (var i = 1; i < columns; i++) {
        final sameRow = tester.getRect(find.byKey(Key('menu-tile-${items[i]}')));
        expect(sameRow.top, first.top);
        expect(sameRow.left, greaterThan(first.left));
      }
      final nextRow = tester.getRect(find.byKey(Key('menu-tile-${items[columns]}')));
      expect(nextRow.top, greaterThan(first.top));
    }

    await selectColumns(tester, 0);
    expect(await selectedColumns(tester), 0);
    expect(
      tester.getRect(find.byKey(Key('menu-tile-${items[1]}'))).top,
      tester.getRect(find.byKey(Key('menu-tile-${items.first}'))).top,
      reason: 'Auto keeps the existing two-column responsive layout at this width',
    );
    expect((await SharedPreferences.getInstance()).getInt('menu_products_per_row'), isNull);
  });

  testWidgets('fixed image rows have a minimum on phones and a maximum on wide screens', (
    tester,
  ) async {
    late int pizza;
    await openMenu(tester, size: const Size(400, 800), (b) {
      pizza = b.addItem(
        b.addCategory('Pizza'),
        'Margherita',
        '18.00',
        imageUrl: '/images/pizza.webp',
      );
    });

    await selectColumns(tester, 4);
    expect(tester.getSize(find.byKey(Key('menu-tile-$pizza'))).height, greaterThanOrEqualTo(128));

    tester.view.physicalSize = const Size(1280, 900);
    await tester.pumpAndSettle();
    await selectColumns(tester, 1);
    expect(tester.getSize(find.byKey(Key('menu-tile-$pizza'))).height, lessThanOrEqualTo(280));
  });

  testWidgets('column preference is restored when the menu is recreated', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await pumpMenuBrowser(tester, testMenu());
    await selectColumns(tester, 3);

    expect((await SharedPreferences.getInstance()).getInt('menu_products_per_row'), 3);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await pumpMenuBrowser(tester, testMenu());
    expect(await selectedColumns(tester), 3);
  });

  testWidgets('invalid stored column preference falls back to Auto', (tester) async {
    SharedPreferences.setMockInitialValues({'menu_products_per_row': 5});
    await pumpMenuBrowser(tester, testMenu());

    expect(await selectedColumns(tester), 0);
  });

  testWidgets('neighbours differ in colour and keep the category border', (tester) async {
    // Spec menu-catalog, "Neighbours differ in colour".
    late int cola, fanta;
    await openMenu(tester, (b) {
      final soft = b.addCategory('Soft drinks');
      cola = b.addItem(soft, 'Cola', '4.50');
      fanta = b.addItem(soft, 'Fanta', '4.50');
    });

    expect(fillOf(tester, cola), isNot(fillOf(tester, fanta)));
    expect(borderOf(tester, cola), borderOf(tester, fanta));
    expect(borderOf(tester, cola), categoryColors.first);
  });

  testWidgets('an item keeps its fill colour with a filter', (tester) async {
    // Spec menu-catalog, "Fill colour stays with a filter".
    late int soft, fanta;
    await openMenu(tester, (b) {
      final pizzas = b.addCategory('Pizza');
      b.addItem(pizzas, 'Margherita', '18.00');
      b.addItem(pizzas, 'Funghi', '19.00');
      soft = b.addCategory('Soft drinks');
      b.addItem(soft, 'Cola', '4.50');
      fanta = b.addItem(soft, 'Fanta', '4.50');
    });
    final fill = fillOf(tester, fanta);

    await tester.tap(find.byKey(Key('category-chip-$soft')));
    await tester.pumpAndSettle();

    expect(fillOf(tester, fanta), fill);
  });

  group('chosen fill colour', () {
    testWidgets('a chosen colour is used on the compact tile', (tester) async {
      // Spec menu-catalog, "Choose a colour".
      late int cola;
      await openMenu(tester, (b) {
        cola = b.addItem(b.addCategory('Soft drinks'), 'Cola', '4.50', fillColor: 8);
      });

      expect(fillOf(tester, cola), itemFillColors[8]);
    });

    testWidgets('two neighbours with the same chosen colour both show it', (tester) async {
      // Spec menu-catalog, "Chosen colour wins".
      late int lager, pils;
      await openMenu(tester, (b) {
        final beer = b.addCategory('Beer');
        lager = b.addItem(beer, 'Lager', '6.00', fillColor: 8);
        pils = b.addItem(beer, 'Pils', '6.00', fillColor: 8);
      });

      expect(fillOf(tester, lager), itemFillColors[8]);
      expect(fillOf(tester, pils), itemFillColors[8]);
      expect(borderOf(tester, lager), categoryColors.first);
      expect(borderOf(tester, pils), categoryColors.first);
    });

    testWidgets('automatic items keep their colour by position', (tester) async {
      late int cola, fanta, sprite;
      await openMenu(tester, (b) {
        final soft = b.addCategory('Soft drinks');
        cola = b.addItem(soft, 'Cola', '4.50');
        fanta = b.addItem(soft, 'Fanta', '4.50', fillColor: 5);
        sprite = b.addItem(soft, 'Sprite', '4.50');
      });

      expect(fillOf(tester, cola), itemFillColors[0]);
      expect(fillOf(tester, fanta), itemFillColors[5]);
      expect(fillOf(tester, sprite), itemFillColors[2]);
    });

    testWidgets('a colour outside the palette falls back to automatic', (tester) async {
      late int cola, fanta;
      await openMenu(tester, (b) {
        final soft = b.addCategory('Soft drinks');
        cola = b.addItem(soft, 'Cola', '4.50', fillColor: itemFillColors.length);
        fanta = b.addItem(soft, 'Fanta', '4.50', fillColor: -1);
      });

      expect(fillOf(tester, cola), itemFillColors[0]);
      expect(fillOf(tester, fanta), itemFillColors[1]);
    });

    testWidgets('a chosen colour stays with a filter', (tester) async {
      late int soft, fanta;
      await openMenu(tester, (b) {
        b.addItem(b.addCategory('Pizza'), 'Margherita', '18.00');
        soft = b.addCategory('Soft drinks');
        b.addItem(soft, 'Cola', '4.50');
        fanta = b.addItem(soft, 'Fanta', '4.50', fillColor: 6);
      });
      expect(fillOf(tester, fanta), itemFillColors[6]);

      await tester.tap(find.byKey(Key('category-chip-$soft')));
      await tester.pumpAndSettle();

      expect(fillOf(tester, fanta), itemFillColors[6]);
    });
  });

  test('text is readable on every fill colour', () {
    // Spec menu-catalog, "Readable text on coloured tiles": WCAG AA, 4.5:1.
    for (final fill in itemFillColors) {
      final text = Color.alphaBlend(itemTextColor, fill);
      final (light, dark) = (fill.computeLuminance(), text.computeLuminance());
      final ratio = (max(light, dark) + 0.05) / (min(light, dark) + 0.05);
      expect(ratio, greaterThanOrEqualTo(4.5), reason: '$fill');
    }
    expect(itemFillColors.toSet(), hasLength(itemFillColors.length));
  });

  testWidgets('an image that cannot be loaded keeps the image tile with a placeholder', (
    tester,
  ) async {
    // Spec menu-catalog, "Image cannot be loaded".
    late int pizza, cola;
    await openMenu(tester, size: const Size(400, 800), (b) {
      final c = b.addCategory('Mixed');
      pizza = b.addItem(c, 'Margherita', '18.00', imageUrl: '/images/missing.webp');
      b.addItem(c, 'Funghi', '19.00', imageUrl: '/images/missing2.webp');
      cola = b.addItem(c, 'Cola', '4.50');
    });
    // Image loading fails in widget tests (no network).
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpAndSettle();

    expect(find.byKey(Key('placeholder-$pizza')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(Key('menu-tile-$pizza'))).height,
      greaterThan(tester.getSize(find.byKey(Key('menu-tile-$cola'))).height * 2),
    );
  });

  testWidgets('item with image loads it from the backend URL', (tester) async {
    await openMenu(tester, (b) {
      b.addItem(b.addCategory('Pizzas'), 'Margherita', '18.00', imageUrl: '/images/abc.webp');
    });

    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as NetworkImage).url, 'http://backend/images/abc.webp');
  });

  testWidgets('tiles carry no type badge', (tester) async {
    // Spec menu-catalog, "No type badge".
    await openMenu(tester, (b) {
      final c = b.addCategory('Mixed');
      b.addItem(c, 'Cola', '4.50');
      b.addItem(c, 'Margherita', '18.00');
    });

    for (final icon in [Icons.local_bar, Icons.restaurant, Icons.spa]) {
      expect(find.byIcon(icon), findsNothing);
    }
  });

  testWidgets('the tile border has the colour of the category, also when filtered', (tester) async {
    // Spec menu-catalog, "Border colour per category".
    late int pizzas, cola, fanta, pizza;
    await openMenu(tester, (b) {
      final drinks = b.addCategory('Soft drinks');
      pizzas = b.addCategory('Pizza');
      cola = b.addItem(drinks, 'Cola', '4.50');
      fanta = b.addItem(drinks, 'Fanta', '4.50');
      pizza = b.addItem(pizzas, 'Margherita', '18.00');
    });

    expect(borderOf(tester, cola), borderOf(tester, fanta));
    expect(borderOf(tester, pizza), isNot(borderOf(tester, cola)));
    final pizzaColor = borderOf(tester, pizza);

    await tester.tap(find.byKey(Key('category-chip-$pizzas')));
    await tester.pumpAndSettle();
    expect(borderOf(tester, pizza), pizzaColor);
  });

  testWidgets('category filter shows only that category', (tester) async {
    late int pizzas, cola, pizza;
    await openMenu(tester, (b) {
      final drinks = b.addCategory('Drinks');
      pizzas = b.addCategory('Pizzas');
      cola = b.addItem(drinks, 'Cola', '4.50');
      pizza = b.addItem(pizzas, 'Margherita', '18.00');
    });

    await selectColumns(tester, 1);
    await tester.tap(find.byKey(Key('category-chip-$pizzas')));
    await tester.pumpAndSettle();
    expect(find.byKey(Key('menu-tile-$pizza')), findsOneWidget);
    expect(find.byKey(Key('menu-tile-$cola')), findsNothing);
    expect(await selectedColumns(tester), 1);

    await tester.tap(find.byKey(const Key('category-chip-all')));
    await tester.pumpAndSettle();
    expect(find.byKey(Key('menu-tile-$cola')), findsOneWidget);
  });

  test('unchanged menu is served from the local copy after a 304', () async {
    final backend = FakeBackend()..addStaff('anna', 'waiter', '4711');
    backend.addItem(backend.addCategory('Drinks'), 'Cola', '4.50');
    backend.sessions['t'] = backend.staff.first;
    final api = MenuApi(
      ApiClient(
        baseUrl: 'http://backend',
        tokenStore: InMemoryTokenStore()..token = 't',
        httpClient: backend.client,
      ),
    );

    final first = await api.load();
    final second = await api.load();
    expect(second, same(first));

    backend.addItem(backend.categories.first['id'] as int, 'Beer', '6.00');
    final third = await api.load();
    expect(third.first.items.map((i) => i.name), ['Cola', 'Beer']);
  });

  testWidgets('a service tile without image shows its duration on a compact tile', (tester) async {
    late int facial;
    final app = AppHarness(tester);
    app.backend.addStaff('anna', 'waiter', '4711', displayName: 'Anna');
    app.backend.salon.useSalon();
    facial = app.backend.addItem(
      app.backend.addCategory('Face'),
      'Facial',
      '120.00',
      durationMin: 60,
    );
    await app.start();
    await app.login('anna', '4711');
    await tester.tap(
      find.descendant(of: find.byType(NavigationRail), matching: find.text('Services')),
    );
    await tester.pumpAndSettle();

    expect(find.text('CHF 120.00 · 60 min'), findsOneWidget);
    expect(find.byKey(Key('placeholder-$facial')), findsNothing);
    expect(
      tester.getSize(find.byKey(Key('menu-tile-$facial'))).height,
      expectedCompactHeight(tester, facial),
    );
  });

  group('denser grid', () {
    // Change denser-order-product-grid: spec menu-catalog, "Tight product grid",
    // "Products per row behind an icon", and "Image tiles without price on the order screen".
    testWidgets('the read-only menu view keeps the price on image tiles', (tester) async {
      late int cola;
      await openMenu(tester, (b) {
        cola = b.addItem(b.addCategory('Drinks'), 'Cola', '4.50', imageUrl: '/images/cola.webp');
      });

      expect(tester.widget<Text>(find.byKey(Key('menu-tile-price-$cola'))).data, 'CHF 4.50');
    });

    testWidgets('Auto keeps 2 columns on a 360 px phone with wider tiles 4 px apart', (
      tester,
    ) async {
      late List<int> items;
      await openMenu(tester, (b) {
        final drinks = b.addCategory('Drinks');
        items = [for (var i = 1; i <= 4; i++) b.addItem(drinks, 'Item $i', '4.50')];
      });
      await pumpPhone(tester, 360);

      final first = tester.getRect(find.byKey(Key('menu-tile-${items[0]}')));
      final second = tester.getRect(find.byKey(Key('menu-tile-${items[1]}')));
      final third = tester.getRect(find.byKey(Key('menu-tile-${items[2]}')));
      expect(second.top, first.top, reason: '2 columns');
      expect(third.top, greaterThan(first.top), reason: 'only 2 columns');
      expect(second.left - first.right, lessThanOrEqualTo(4));
      expect(third.top - first.bottom, lessThanOrEqualTo(4));
      expect(first.left, lessThanOrEqualTo(8));
      // 162 px with the former 12 px gap and padding.
      expect(first.width, greaterThan(162));
      expect(tester.takeException(), isNull);
    });

    testWidgets('3 per row fit a 360 px phone without overflow', (tester) async {
      late List<int> items;
      await openMenu(tester, (b) {
        final drinks = b.addCategory('Drinks');
        items = [
          for (var i = 1; i <= 6; i++) b.addItem(drinks, 'Spaghetti Carbonara grande $i', '24.00'),
        ];
      });
      await pumpPhone(tester, 360);
      await selectColumns(tester, 3);

      final rects = [
        for (final id in items.take(3)) tester.getRect(find.byKey(Key('menu-tile-$id'))),
      ];
      expect(rects.map((r) => r.top).toSet(), hasLength(1));
      expect(rects[1].left - rects[0].right, lessThanOrEqualTo(4));
      expect(rects[2].left - rects[1].right, lessThanOrEqualTo(4));
      expect(rects[2].right, lessThanOrEqualTo(360));
      expect(tester.takeException(), isNull);
    });

    testWidgets('products per row sit behind a grid icon at the end of the chip row', (
      tester,
    ) async {
      late int drinks;
      await openMenu(tester, (b) {
        drinks = b.addCategory('Drinks');
        b.addItem(drinks, 'Cola', '4.50');
      });

      expect(find.text('Products per row'), findsNothing);
      expect(
        find.descendant(of: columnsSelector(), matching: find.byIcon(Icons.grid_view)),
        findsOneWidget,
      );
      expect(tester.widget<PopupMenuButton<int>>(columnsSelector()).tooltip, 'Products per row');
      final chip = tester.getRect(find.byKey(Key('category-chip-$drinks')));
      final icon = tester.getRect(columnsSelector());
      expect(icon.left, greaterThan(chip.right));
      expect(icon.center.dy, closeTo(chip.center.dy, 4), reason: 'in the chip row');
      expect(icon.height, greaterThanOrEqualTo(48));
      expect(await selectedColumns(tester), 0);
    });
  });

  group('on a phone', () {
    // Spec phone-usability, "Item price readable" and "Long item name fits the tile".
    for (final scale in [1.0, 1.3]) {
      testWidgets('a compact tile has a large name and a readable price at ${scale * 100}% text', (
        tester,
      ) async {
        late int cola, spaghetti;
        await openMenu(tester, (b) {
          final c = b.addCategory('Mixed');
          cola = b.addItem(c, 'Cola', '4.50');
          spaghetti = b.addItem(c, 'Spaghetti Carbonara grande', '24.00');
        });
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpPhone(tester, 360);

        final name = find.descendant(
          of: find.byKey(Key('menu-tile-$spaghetti')),
          matching: find.text('Spaghetti Carbonara grande'),
        );
        expect(fontSizeOf(tester, name), greaterThanOrEqualTo(16));
        expect(tester.widget<Text>(name).maxLines, 2);
        expect(
          fontSizeOf(tester, find.byKey(Key('menu-tile-price-$cola'))),
          greaterThanOrEqualTo(14),
        );
        final tile = tester.getRect(find.byKey(Key('menu-tile-$spaghetti')));
        final price = tester.getRect(find.byKey(Key('menu-tile-price-$spaghetti')));
        expect(
          tile.contains(price.bottomRight - const Offset(1, 1)),
          isTrue,
          reason: 'price visible',
        );
        expect(tile.height, expectedCompactHeight(tester, spaghetti));
        expect(tile.height, greaterThan(76));
        expectMinFontSize(tester, 14);
        expect(tester.takeException(), isNull);
      });
    }
  });

  // Change add-optional-inventory: spec inventory, "Sold-out items in the
  // order screen".
  group('sold out', () {
    Future<(AppHarness, int, int)> startOrdering(WidgetTester tester) async {
      final app = AppHarness(tester);
      final b = app.backend;
      b.addStaff('anna', 'waiter', '4711', displayName: 'Anna');
      b.salon.useTemplate('counter');
      b.salon.settings = {
        ...b.salon.settings,
        'features': {...b.salon.settings['features'] as Map, 'inventory': true},
      };
      final desserts = b.addCategory('Desserts');
      final tiramisu = b.addItem(desserts, 'Tiramisu', '9.00');
      final panna = b.addItem(desserts, 'Panna cotta', '8.00');
      b.track(tiramisu, 0);
      await app.start();
      await app.login('anna', '4711');
      return (app, tiramisu, panna);
    }

    Finder sendButton() => find.byKey(const Key('order-send'));
    String sendLabel(WidgetTester tester) => tester
        .widget<Text>(find.descendant(of: sendButton(), matching: find.byType(Text)).last)
        .data!;

    // Scenario "Sold-out tile".
    testWidgets('a tracked item with stock 0 is greyed out and cannot be added', (tester) async {
      final (_, tiramisu, panna) = await startOrdering(tester);

      final tile = find.byKey(Key('menu-tile-$tiramisu'));
      expect(find.descendant(of: tile, matching: find.text('Sold out')), findsOneWidget);
      expect(find.byKey(Key('menu-tile-price-$tiramisu')), findsNothing);
      expect(
        tester.widget<Opacity>(find.ancestor(of: tile, matching: find.byType(Opacity)).first).opacity,
        lessThan(1),
      );
      // Other tiles look as before and show no stock.
      expect(find.byKey(Key('menu-tile-price-$panna')), findsOneWidget);
      expect(find.ancestor(of: find.byKey(Key('menu-tile-$panna')), matching: find.byType(Opacity)), findsNothing);

      await tester.tap(tile);
      await tester.pump();
      expect(sendLabel(tester), isNot(contains('(1)')));
      await tester.tap(find.byKey(Key('menu-tile-$panna')));
      await tester.pump();
      expect(sendLabel(tester), contains('(1)'));
    });

    // Scenario "Back in stock".
    testWidgets('after a goods receipt and a menu refresh the tile is normal again', (tester) async {
      final (app, tiramisu, _) = await startOrdering(tester);
      expect(find.text('Sold out'), findsOneWidget);

      // A goods receipt of 6 on the admin's device.
      app.backend.items.firstWhere((i) => i['id'] == tiramisu)['stock'] = 6;
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.text('Sold out'), findsNothing);
      expect(find.byKey(Key('menu-tile-price-$tiramisu')), findsOneWidget);
      await tester.tap(find.byKey(Key('menu-tile-$tiramisu')));
      await tester.pump();
      expect(sendLabel(tester), contains('(1)'));
    });
  });
}
