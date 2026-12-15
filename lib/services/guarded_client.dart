import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

/// La app frenó una petición antes de enviarla.
class RequestBlockedException extends http.ClientException {
  RequestBlockedException(super.message, [super.uri]);
}

/// Cuántas peticiones se permiten en un período.
class RequestLimit {
  const RequestLimit(this.max, this.window);

  final int max;
  final Duration window;
}

/// Cliente de red de toda la app, con freno:
///
/// - Solo habla por HTTPS con los servidores de [allowedHosts].
/// - No pasa de [limit] peticiones por servidor (o el suyo en [hostLimits]).
/// - Dos peticiones iguales a la vez se convierten en una.
/// - Si un servidor responde «demasiadas peticiones» o falla seguido, se le
///   deja descansar cada vez más tiempo, en vez de insistir.
/// - Ninguna petición espera más de [timeout].
/// - Corta las respuestas de más de [maxBytes], para que un servidor no pueda
///   llenar la memoria del teléfono.
class GuardedClient extends http.BaseClient {
  GuardedClient({
    required this.allowedHosts,
    http.Client? inner,
    this.limit = const RequestLimit(40, Duration(seconds: 30)),
    this.hostLimits = const {},
    this.maxBytes = 8 * 1024 * 1024,
    this.timeout = const Duration(seconds: 12),
    DateTime Function()? clock,
  }) : _inner = inner ?? http.Client(),
       _clock = clock ?? DateTime.now;

  final Set<String> allowedHosts;
  final RequestLimit limit;
  final Map<String, RequestLimit> hostLimits;
  final int maxBytes;
  final Duration timeout;
  final http.Client _inner;
  final DateTime Function() _clock;

  final Map<String, Queue<DateTime>> _sent = {};
  final Map<String, int> _failures = {};
  final Map<String, DateTime> _restUntil = {};
  final Map<String, Future<http.Response>> _inFlight = {};

  static const int _failuresBeforeRest = 3;
  static const Duration _maxRest = Duration(minutes: 5);

  @override
  Future<http.Response> get(Uri url, {Map<String, String>? headers}) {
    final key = url.toString();
    final pending = _inFlight[key];
    if (pending != null) return pending;
    final request = super
        .get(url, headers: headers)
        .timeout(
          timeout,
          onTimeout: () {
            _fail(url.host);
            throw TimeoutException('El servidor no responde', timeout);
          },
        );
    _inFlight[key] = request;
    return request.whenComplete(() => _inFlight.remove(key));
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final url = request.url;
    final host = url.host;
    if (url.scheme != 'https' || !allowedHosts.contains(host)) {
      throw RequestBlockedException('Servidor no permitido', url);
    }
    final now = _clock();
    final rest = _restUntil[host];
    if (rest != null && now.isBefore(rest)) {
      throw RequestBlockedException('El servidor está descansando', url);
    }
    final hostLimit = hostLimits[host] ?? limit;
    final sent = _sent.putIfAbsent(host, Queue.new);
    while (sent.isNotEmpty && now.difference(sent.first) >= hostLimit.window) {
      sent.removeFirst();
    }
    if (sent.length >= hostLimit.max) {
      throw RequestBlockedException('Demasiadas peticiones seguidas', url);
    }
    sent.add(now);

    // Una redirección podría llevar a un servidor que no está en la lista.
    request.followRedirects = false;
    final http.StreamedResponse response;
    try {
      response = await _inner.send(request);
    } on Object {
      _fail(host);
      rethrow;
    }
    if (response.statusCode == 429 || response.statusCode == 503) {
      _fail(host, retryAfter: _retryAfter(response.headers['retry-after']));
    } else if (response.statusCode >= 500) {
      _fail(host);
    } else {
      _failures.remove(host);
      _restUntil.remove(host);
    }
    if ((response.contentLength ?? 0) > maxBytes) {
      unawaited(response.stream.listen(null).cancel());
      throw RequestBlockedException('Respuesta demasiado grande', url);
    }
    return http.StreamedResponse(
      _limited(response.stream, url),
      response.statusCode,
      contentLength: response.contentLength,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  /// El tamaño anunciado puede faltar o ser falso: se cuenta lo que llega.
  Stream<List<int>> _limited(Stream<List<int>> body, Uri url) async* {
    var received = 0;
    await for (final chunk in body) {
      received += chunk.length;
      if (received > maxBytes) {
        throw RequestBlockedException('Respuesta demasiado grande', url);
      }
      yield chunk;
    }
  }

  void _fail(String host, {Duration? retryAfter}) {
    final failures = (_failures[host] ?? 0) + 1;
    _failures[host] = failures;
    Duration? rest = retryAfter;
    if (rest == null && failures >= _failuresBeforeRest) {
      // 5 s, 10 s, 20 s… hasta 5 minutos.
      final steps = math.min(failures - _failuresBeforeRest, 6);
      rest = Duration(seconds: 5 * (1 << steps));
    }
    if (rest == null) return;
    if (rest > _maxRest) rest = _maxRest;
    _restUntil[host] = _clock().add(rest);
  }

  static Duration? _retryAfter(String? header) {
    final seconds = int.tryParse(header?.trim() ?? '');
    return seconds == null || seconds <= 0 ? null : Duration(seconds: seconds);
  }

  @override
  void close() => _inner.close();
}
