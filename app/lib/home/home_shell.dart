import 'package:flutter/material.dart';

import '../admin/menu_admin_api.dart';
import '../admin/menu_admin_screen.dart';
import '../admin/printers_api.dart';
import '../admin/printers_screen.dart';
import '../admin/staff_api.dart';
import '../admin/staff_screen.dart';
import '../admin/tables_api.dart';
import '../admin/tables_admin_prefs.dart';
import '../admin/tables_screen.dart';
import '../auth/session.dart';
import '../branding/business_logo.dart';
import '../branding/paynesh_logo.dart';
import '../bridge/bridge_screen.dart';
import '../customers/customer_api.dart';
import '../customers/customers_screen.dart';
import '../export/export_api.dart';
import '../floorplan/floor_plan_api.dart';
import '../floorplan/floor_plan_screen.dart';
import '../invoices/invoice_api.dart';
import '../invoices/invoice_screen.dart';
import '../invoices/invoices_screen.dart';
import '../inventory/inventory_api.dart';
import '../inventory/inventory_screen.dart';
import '../l10n/language.dart';
import '../l10n/language_controller.dart';
import '../menu/menu_api.dart';
import '../menu/menu_screen.dart';
import '../orders/draft_store.dart';
import '../orders/order_api.dart';
import '../orders/order_history_screen.dart';
import '../orders/order_screen.dart';
import '../orders/table_group_prefs.dart';
import '../report/report_api.dart';
import '../report/report_screen.dart';
import 'section_guard.dart';
import '../settings/currency_scope.dart';
import '../settings/settings_api.dart';
import '../settings/settings_controller.dart';
import '../settings/settings_models.dart';
import '../settings/settings_screen.dart';
import '../settings/trial_banner.dart';
import '../station/station_api.dart';
import '../station/station_devices.dart';
import '../station/station_screen.dart';

/// Main layout after login. Admin-only sections are hidden for waiters
/// (the backend enforces the same rules). The sections follow the
/// installation mode: tables and stations in event mode; customers, invoices,
/// and the sales report in salon mode (spec venue-mode, "Functions per mode").
class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.session,
    required this.stationDevices,
    this.bridge,
    this.language,
  });

  final SessionController session;

  /// Receives the business language whenever the settings are loaded or
  /// saved (change add-multilanguage-support, design D8).
  final LanguageController? language;
  final StationDevices stationDevices;

  /// USB printers and bridge tokens of this device (change add-escpos-printers).
  final BridgeSetup? bridge;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _Section {
  const _Section(this.id, this.label, this.icon, this.build);

  /// Stays the same when the language or a term changes.
  final String id;
  final String label;
  final IconData icon;
  final Widget Function() build;
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;

  /// The id of the open section. Sections come and go with the features, so
  /// the open section is found again by its id rather than its position.
  String? _selectedId;
  late final _menuApi = MenuApi(widget.session.api);
  late final _orderApi = OrderApi(widget.session.api);
  late final _tablesApi = TablesApi(widget.session.api);
  late final _floorPlanApi = FloorPlanApi(widget.session.api);
  late final _settings = SettingsController(
    SettingsApi(widget.session.api),
    language: widget.language,
    admin: widget.session.me!.isAdmin,
  );
  late final _customerApi = CustomerApi(widget.session.api);
  late final _invoiceApi = InvoiceApi(widget.session.api);

  /// The open orders of this login, kept while switching sections (change
  /// open-orders-per-table, design D1).
  final _drafts = DraftStore();

  /// Asks the open section before switching (change add-floor-plan).
  final _guard = SectionGuard();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.session.api.onFeatureDisabled = _settings.load;
    _settings.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.session.api.onFeatureDisabled = null;
    _settings.dispose();
    _drafts.dispose();
    super.dispose();
  }

  /// A feature change by an admin reaches this device on its next resume.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _settings.load();
  }

  List<_Section> _sections(Me me, AppSettings settings) {
    if (me.isStation) return _stationSections();
    // Sections follow the features (spec business-features, "Functions follow
    // the features"); menu, orders, printers, staff, and settings always exist.
    final terms = settings.terms;
    final customers = settings.has(Feature.customers);
    final invoices = settings.has(Feature.invoices);
    final services = terms.items.toLowerCase().startsWith('service');
    final l10n = context.l10n;
    return [
      _Section(
        'order',
        l10n.homeSectionOrder,
        Icons.add_shopping_cart,
        () => OrderScreen(
          orderApi: _orderApi,
          menuApi: _menuApi,
          tablesApi: _tablesApi,
          drafts: _drafts,
          tables: settings.has(Feature.tables),
          groupPrefs: TableGroupPrefs(me.id),
          customerApi: customers ? _customerApi : null,
          invoiceApi: invoices ? _invoiceApi : null,
          sendTerm: terms.send,
        ),
      ),
      _Section(
        'history',
        l10n.homeSectionHistory,
        Icons.receipt_long,
        () => OrderHistoryScreen(
          orderApi: _orderApi,
          isAdmin: me.isAdmin,
          tablesApi: settings.has(Feature.tables) ? _tablesApi : null,
          groupPrefs: settings.has(Feature.tables)
              ? TableGroupPrefs(me.id)
              : null,
          exportApi: me.isAdmin ? ExportApi(widget.session.api) : null,
          invoiceApi: invoices ? _invoiceApi : null,
          selfOrdering: settings.has(Feature.selfOrdering),
        ),
      ),
      if (customers)
        _Section(
          'customer',
          l10n.homeSectionCustomer,
          Icons.people,
          () => CustomersScreen(
            api: _customerApi,
            isAdmin: me.isAdmin,
            openInvoice: (context, id) =>
                openInvoice(context, _invoiceApi, id, isAdmin: me.isAdmin),
          ),
        ),
      if (invoices)
        _Section(
          'invoices',
          l10n.homeSectionInvoices,
          Icons.request_quote,
          () => InvoicesScreen(api: _invoiceApi, isAdmin: me.isAdmin),
        ),
      _Section(
        'items',
        terms.items,
        services ? Icons.spa : Icons.restaurant_menu,
        () => MenuScreen(menuApi: _menuApi),
      ),
      // After the items, so order and history keep their bar positions
      // (change add-floor-plan, design D6).
      if (settings.has(Feature.tables))
        _Section(
          'floorplan',
          l10n.homeSectionFloorPlan,
          Icons.map_outlined,
          () => FloorPlanScreen(api: _floorPlanApi),
        ),
      if (me.isAdmin && settings.has(Feature.salesReport))
        _Section(
          'report',
          l10n.homeSectionReport,
          Icons.insights,
          () => ReportScreen(api: ReportApi(widget.session.api)),
        ),
      if (me.isAdmin && settings.has(Feature.inventory))
        _Section(
          'inventory',
          l10n.homeSectionInventory,
          Icons.inventory_2,
          () => InventoryScreen(api: InventoryApi(widget.session.api)),
        ),
      if (me.isAdmin)
        _Section(
          'items-setup',
          l10n.homeSectionItemsSetup(terms.items),
          Icons.edit_note,
          () => MenuAdminScreen(
            api: MenuAdminApi(widget.session.api),
            terms: terms,
            vatEnabled: settings.vatEnabled,
          ),
        ),
      if (me.isAdmin && settings.has(Feature.tables))
        _Section(
          'tables',
          l10n.homeSectionTables,
          Icons.table_restaurant,
          () => TablesScreen(
            api: _tablesApi,
            selfOrdering: settings.has(Feature.selfOrdering),
            prefs: TablesAdminPrefs(me.id),
            floorPlanApi: _floorPlanApi,
          ),
        ),
      if (me.isAdmin)
        _Section(
          'printers',
          l10n.homeSectionPrinters,
          Icons.print,
          () => PrintersScreen(
            api: PrintersApi(widget.session.api),
            receipts: invoices,
            usbPort: widget.bridge?.port,
            bridgeStore: widget.bridge?.store,
            onOpenBridge: () =>
                Navigator.of(context).pushNamed(BridgeScreen.route),
          ),
        ),
      if (me.isAdmin)
        _Section(
          'staff',
          l10n.homeSectionStaff,
          Icons.badge,
          () => StaffScreen(
            api: StaffApi(widget.session.api),
            me: me,
            terms: terms,
            stations: settings.has(Feature.stations),
          ),
        ),
      if (me.isAdmin)
        _Section(
          'settings',
          l10n.homeSectionSettings,
          Icons.settings,
          () => SettingsScreen(
            api: _settings.api,
            controller: _settings,
            currentUserName: me.displayName,
          ),
        ),
    ];
  }

  /// A station sees only the station view (spec staff-access, station permissions).
  List<_Section> _stationSections() => [
    _Section(
      'station',
      context.l10n.homeSectionStation,
      Icons.print,
      () => StationScreen(
        api: StationApi(widget.session.api),
        devices: widget.stationDevices,
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _settings,
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final me = widget.session.me!;
    final settings = _settings.settings;
    if (settings == null) return _loading(me);
    final sections = _sections(me, settings);
    final byLabel = _selectedId == null
        ? -1
        : sections.indexWhere((s) => s.id == _selectedId);
    final index = byLabel >= 0 ? byLabel : _index.clamp(0, sections.length - 1);
    _index = index;
    _selectedId = sections[index].id;
    final wide = MediaQuery.sizeOf(context).width >= 720;

    return CurrencyScope(
      controller: _settings,
      child: Scaffold(
        appBar: AppBar(
          title: _title(sections[index].label),
          // Business logo, then the user name on wide screens only, then
          // logout (change show-business-logo-in-app-bar, design D4).
          actions: [
            if (settings.logoUrl case final logoUrl?)
              Center(
                child: BusinessLogo(
                  url: _settings.api.resolve(logoUrl),
                  businessName: settings.businessName,
                ),
              ),
            if (wide) ...[
              const SizedBox(width: 12),
              Center(
                child: Text(me.displayName, key: const Key('current-user')),
              ),
              const SizedBox(width: 8),
            ],
            IconButton(
              key: const Key('logout'),
              tooltip: context.l10n.homeLogOut,
              icon: const Icon(Icons.logout),
              onPressed: widget.session.logout,
            ),
          ],
        ),
        body: Column(
          children: [
            if (_settings.license case final license? when license.trial)
              TrialBanner(status: license),
            Expanded(child: _sectionArea(sections, index, wide)),
          ],
        ),
        bottomNavigationBar: !wide && sections.length > 1
            ? _bottomBar(sections, index)
            : null,
      ),
    );
  }

  Widget _sectionArea(List<_Section> sections, int index, bool wide) => Row(
    children: [
      if (wide && sections.length > 1)
        NavigationRail(
          selectedIndex: index,
          labelType: NavigationRailLabelType.all,
          onDestinationSelected: _select,
          destinations: [
            for (final s in sections)
              NavigationRailDestination(
                icon: Icon(s.icon),
                label: Text(s.label),
              ),
          ],
        ),
      Expanded(
        child: SectionGuardScope(guard: _guard, child: sections[index].build()),
      ),
    ],
  );

  /// The compact logo before the section title (change add-app-logo, design
  /// D4); below 400 px the logo shrinks to the mark.
  Widget _title(String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const PayneshLogo.compact(),
      const SizedBox(width: 12),
      Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
    ],
  );

  /// Before the settings are known the sections cannot be built.
  Widget _loading(Me me) => Scaffold(
    appBar: AppBar(
      title: const PayneshLogo.compact(),
      actions: [
        IconButton(
          key: const Key('logout'),
          tooltip: context.l10n.homeLogOut,
          icon: const Icon(Icons.logout),
          onPressed: widget.session.logout,
        ),
      ],
    ),
    body: Center(
      child: _settings.error == null
          ? const CircularProgressIndicator()
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_settings.error!, key: const Key('settings-error')),
                TextButton(
                  onPressed: _settings.load,
                  child: Text(context.l10n.commonRetry),
                ),
              ],
            ),
    ),
  );

  /// Phone navigation, icon-only (spec phone-usability, "Icon-only bottom
  /// navigation on phones"): the labels stay as tooltips and accessibility
  /// names. More than [_maxBarItems] icons would crowd the bar and shrink the
  /// touch targets, so the waiter sections stay in the bar and the admin
  /// sections move into "More".
  static const _maxBarItems = 4;
  static const _barSections = _maxBarItems - 1;

  Widget _bottomBar(List<_Section> sections, int index) {
    final overflow = sections.length > _maxBarItems;
    final inBar = overflow ? sections.take(_barSections).toList() : sections;
    return NavigationBar(
      labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
      height: 64,
      selectedIndex: overflow && index >= _barSections ? _barSections : index,
      onDestinationSelected: (i) {
        if (overflow && i == _barSections) {
          _showMore(sections, index);
        } else {
          _select(i);
        }
      },
      destinations: [
        for (final s in inBar)
          NavigationDestination(icon: Icon(s.icon), label: s.label),
        if (overflow)
          NavigationDestination(
            key: const Key('nav-more'),
            icon: const Icon(Icons.more_horiz),
            label: context.l10n.homeMore,
          ),
      ],
    );
  }

  Future<void> _showMore(List<_Section> sections, int index) async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      // Spec phone-usability, "Navigation menus stay clear of the system
      // bars": the sheet may grow up to the status bar, and its list scrolls
      // when the entries do not fit. The bottom inset is list padding, so the
      // last entry scrolls above the navigation bar while the sheet background
      // still reaches the screen edge.
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewPaddingOf(context).bottom,
              ),
              children: [
                for (var i = _barSections; i < sections.length; i++)
                  ListTile(
                    leading: Icon(sections[i].icon),
                    title: Text(sections[i].label),
                    selected: i == index,
                    onTap: () => Navigator.pop(context, i),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (picked != null) await _select(picked);
  }

  /// Opens section [i] once the open section agrees to be left.
  Future<void> _select(int i) async {
    if (i == _index) return;
    if (!await _guard.mayLeave() || !mounted) return;
    setState(() {
      _index = i;
      _selectedId = null;
    });
  }
}
