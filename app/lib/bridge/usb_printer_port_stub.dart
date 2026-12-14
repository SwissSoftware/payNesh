import '../admin/printers_api.dart' show UsbIdentity;
import 'usb_printer_port.dart';

UsbPrinterPort createUsbPrinterPort() => UnsupportedUsbPrinterPort();

/// iOS and other platforms: Apple allows no generic USB printers.
class UnsupportedUsbPrinterPort implements UsbPrinterPort {
  @override
  bool get supported => false;

  @override
  bool get chooser => false;

  @override
  Future<List<UsbPrinterDevice>> list() async => const [];

  @override
  Future<UsbPrinterDevice?> requestNew() async => null;

  @override
  Future<UsbPrinterConnection> open(UsbIdentity identity) =>
      Future.error(UnsupportedError('USB printers are not supported on this device'));
}
