import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// Answers the system file picker in tests that run the whole app, where the
/// screens use `pickImageFromDevice` (change show-business-logo-in-app-bar).
class FakeFilePicker extends FilePickerPlatform {
  FakeFilePicker._(this.name, this.bytes);

  /// Makes the app's file picker return [bytes] as [name] until [restore].
  static FakeFilePicker install(String name, List<int> bytes) {
    final fake = FakeFilePicker._(name, bytes);
    fake._previous = FilePickerPlatform.instance;
    FilePickerPlatform.instance = fake;
    return fake;
  }

  final String name;
  final List<int> bytes;
  late final FilePickerPlatform _previous;

  void restore() => FilePickerPlatform.instance = _previous;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => _PickedFile(name, Uint8List.fromList(bytes));
}

final class _PickedFile extends PlatformFile {
  _PickedFile(this.name, this._bytes);

  @override
  final String name;
  final Uint8List _bytes;

  @override
  Uri get uri => Uri(scheme: 'memory', path: name);

  /// Not used by the app; the type comes from `package:cross_file`.
  @override
  get xFile => throw UnimplementedError();

  @override
  int? lengthSync() => _bytes.length;

  @override
  Future<int?> length() async => _bytes.length;

  @override
  Future<Uint8List> readAsBytes() async => _bytes;

  @override
  Stream<Uint8List> readAsByteStream() => Stream.value(_bytes);
}
