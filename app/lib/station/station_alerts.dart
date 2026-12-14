import '../bridge/escpos_status.dart' show printerStateLabel;
import '../l10n/language.dart';
import 'station_models.dart';

/// A ticket that waited longer than this raises an alert.
const waitingAlertSeconds = 30;

/// Without an answer from the server for longer than this, the station alerts.
const connectionAlertAfter = Duration(seconds: 10);

/// Why the station alerts right now (spec print-station, "Station alerts"),
/// in the language of [texts]. Empty when everything is fine; the alert then
/// ends by itself.
List<String> alertCauses(
  AppLocalizations texts,
  List<StationPrinter> printers, {
  Duration? noConnectionFor,
}) {
  final causes = <String>[];
  if (noConnectionFor != null && noConnectionFor > connectionAlertAfter) {
    causes.add(texts.apiNoConnection);
  }
  for (final p in printers) {
    if (p.hasProblem) {
      final status = printerStateLabel(texts, p.status);
      causes.add(
        p.waiting > 0
            ? texts.stationAlertStatusWaiting(p.name, status, p.waiting)
            : texts.stationAlertStatus(p.name, status),
      );
    } else if ((p.oldestWaitingSeconds ?? 0) > waitingAlertSeconds) {
      causes.add(texts.stationAlertWaitingLong(p.name, p.waiting, '${p.oldestWaitingSeconds}'));
    }
    if (p.unclear > 0) {
      causes.add(texts.stationAlertUnclear(p.name, p.unclear));
    }
  }
  return causes;
}
