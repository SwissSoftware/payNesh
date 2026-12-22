import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paynesh_pos/admin/printers_api.dart';
import 'package:paynesh_pos/l10n/app_localizations.dart';

/// Admin texts in other languages (change add-multilanguage-support, design D7).
void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final de = lookupAppLocalizations(const Locale('de'));

  test('English lower-cases the item term, German keeps the term as entered', () {
    expect(en.adminMenuAddItem('service', 'Services'), 'Add service');
    expect(de.adminMenuAddItem('leistungen', 'Leistungen'), 'Zu Leistungen hinzufügen');
    expect(en.adminMenuInactiveHint('menu', 'Menu'), 'Inactive menu are not offered when taking orders');
    expect(de.adminMenuInactiveHint('menü', 'Menü'), contains('Menü'));
    expect(en.staffRoleInText('waiter', 'Waiter'), 'waiter');
    expect(de.staffRoleInText('servicekraft', 'Servicekraft'), 'Servicekraft');
  });

  test('printer states, search reasons, and connections are translated; unknown values stay', () {
    expect(printerStatusLabel(en, 'paper end'), 'paper end');
    expect(printerStatusLabel(de, 'paper end'), 'Papierende');
    expect(printerStatusLabel(de, 'on fire'), 'on fire');
    expect(foundReasonLabel(de, 'no connection'), 'keine Verbindung');
    expect(foundReasonLabel(de, 'other reason'), 'other reason');
    expect(PrinterConnection.label(de, PrinterConnection.usb), 'USB an einem Gerät');
    expect(PrinterConnection.label(de, 'bluetooth'), 'bluetooth');
  });

  test('open tickets count with and without unclear ones', () {
    expect(en.printerOpenTicketsCount('Bar', 1, 0), 'Bar has 1 open ticket.');
    expect(en.printerOpenTicketsCount('Bar', 3, 2), 'Bar has 3 open tickets (2 unclear).');
    expect(de.printerOpenTicketsCount('Bar', 3, 0), 'Bar hat 3 offene Bons.');
  });
  test('floor plan texts exist in every language (change add-floor-plan)', () {
    for (final code in const ['en', 'de', 'fr', 'it', 'es']) {
      final l = lookupAppLocalizations(Locale(code));
      for (final text in [
        l.homeSectionFloorPlan, l.adminTablesViewList, l.adminTablesViewPlan, l.floorPlanEmpty,
        l.floorPlanPhoneHint, l.floorPlanNotPlaced, l.floorPlanZones, l.floorPlanDecoration,
        l.floorPlanKindWall, l.floorPlanKindBar, l.floorPlanKindEntrance, l.floorPlanKindLabel,
        l.floorPlanRemove, l.floorPlanDiscardTitle, l.floorPlanStay, l.floorPlanDiscardConfirm,
      ]) {
        expect(text.trim(), isNotEmpty, reason: code);
      }
      expect(l.floorPlanZoneOf('Terrace'), contains('Terrace'));
      expect(l.floorPlanIncrease('X'), contains('X'));
    }
    expect(lookupAppLocalizations(const Locale('de')).homeSectionFloorPlan, 'Tischplan');
  });
}
