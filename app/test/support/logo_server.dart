import 'dart:async';
import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// Serves images to `Image.network` in widget tests (change
/// show-business-logo-in-app-bar). The default test HTTP client answers 400,
/// so without it a network image never loads.
///
/// Paths in [images] answer 200 with their bytes, every other URL 404.
/// Use [withLogoServer]: Flutter checks that the debug hook is unset again
/// before the tear-downs run.
class LogoServer {
  LogoServer(this.images) {
    debugNetworkImageHttpClientProvider = () => _FakeHttpClient(this);
  }

  /// Image bytes by URL path, e.g. `/logos/logo-1.png`.
  final Map<String, List<int>> images;

  /// The URLs asked for, in order.
  final requested = <Uri>[];

  void stop() => debugNetworkImageHttpClientProvider = null;
}

/// Runs [body] with a [LogoServer] for [images] and stops it afterwards, also
/// when [body] fails.
Future<void> withLogoServer(
  Map<String, List<int>> images,
  Future<void> Function(LogoServer server) body,
) async {
  final server = LogoServer(images);
  try {
    await body(server);
  } finally {
    server.stop();
  }
}

/// Lets requested images load and decode (decoding runs outside the fake
/// test clock), then rebuilds.
Future<void> loadImages(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

class _FakeHttpClient implements HttpClient {
  _FakeHttpClient(this._server);
  final LogoServer _server;

  @override
  bool autoUncompress = false;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async {
    _server.requested.add(url);
    return _FakeRequest(_server.images[url.path]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRequest implements HttpClientRequest {
  _FakeRequest(this._bytes);
  final List<int>? _bytes;

  @override
  final HttpHeaders headers = _FakeHeaders();

  @override
  Future<HttpClientResponse> close() async => _FakeResponse(_bytes);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeHeaders implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeResponse extends Stream<List<int>> implements HttpClientResponse {
  _FakeResponse(this._bytes);
  final List<int>? _bytes;

  @override
  int get statusCode => _bytes == null ? HttpStatus.notFound : HttpStatus.ok;

  @override
  int get contentLength => _bytes?.length ?? 0;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.fromIterable([if (_bytes != null) _bytes]).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
