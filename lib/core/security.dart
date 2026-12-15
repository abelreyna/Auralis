import 'dart:io' show InternetAddress, InternetAddressType;

/// Comprobaciones de los datos que llegan de fuera (catálogos públicos que
/// cualquiera puede editar, enlaces, metadatos de las emisoras).

/// Dirección más larga que se acepta.
const int maxUrlLength = 2048;

/// `true` si [url] es una dirección web de internet (`http` o `https`).
///
/// En Radio Browser cualquiera puede publicar una «emisora». Sin este filtro,
/// una dirección como `http://192.168.1.1/...` haría que el teléfono llamara
/// al router o a otros equipos de la casa al tocarla.
bool isPublicWebUrl(String url) {
  if (url.isEmpty || url.length > maxUrlLength) return false;
  final uri = Uri.tryParse(url);
  if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
    return false;
  }
  // `http://usuario:clave@sitio` solo sirve para engañar.
  if (uri.userInfo.isNotEmpty) return false;
  return _isPublicHost(uri.host);
}

final RegExp _ipv4 = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');
final RegExp _numericLabel = RegExp(r'^(0x[0-9a-f]*|\d+)$');
const List<String> _localSuffixes = [
  '.localhost',
  '.local',
  '.internal',
  '.lan',
  '.home',
  '.home.arpa',
  '.intranet',
];

bool _isPublicHost(String rawHost) {
  var host = rawHost.toLowerCase();
  if (host.endsWith('.')) host = host.substring(0, host.length - 1);
  if (host.isEmpty) return false;
  if (host.contains(':')) return _isPublicIpv6(host);
  if (_ipv4.hasMatch(host)) return _isPublicIpv4(host);
  // Un nombre sin punto (`router`) es de la red local.
  if (!host.contains('.')) return false;
  // `0x7f.1` o `127.1` son formas raras de escribir una IP.
  if (_numericLabel.hasMatch(host.split('.').last)) return false;
  return !_localSuffixes.any(host.endsWith);
}

bool _isPublicIpv4(String host) {
  final parts = host.split('.');
  // Con ceros delante algunos sistemas leen el número en octal.
  if (parts.any((part) => part.length > 1 && part.startsWith('0'))) {
    return false;
  }
  return _arePublicIpv4Bytes(parts.map(int.parse).toList());
}

bool _arePublicIpv4Bytes(List<int> bytes) {
  if (bytes.any((byte) => byte > 255)) return false;
  final a = bytes[0];
  final b = bytes[1];
  return !(a == 0 ||
      a == 10 ||
      a == 127 ||
      (a == 100 && b >= 64 && b <= 127) ||
      (a == 169 && b == 254) ||
      (a == 172 && b >= 16 && b <= 31) ||
      (a == 192 && b == 168) ||
      (a == 192 && b == 0 && bytes[2] == 0) ||
      (a == 198 && (b == 18 || b == 19)) ||
      a >= 224);
}

bool _isPublicIpv6(String host) {
  // `fe80::1%eth0` lleva la interfaz de red: siempre es local.
  if (host.contains('%')) return false;
  final address = InternetAddress.tryParse(host);
  if (address == null || address.type != InternetAddressType.IPv6) {
    return false;
  }
  final bytes = address.rawAddress;
  // Una IPv4 dentro de una IPv6 (`::ffff:192.168.1.1`, `64:ff9b::/96`).
  final embedded =
      (bytes.take(10).every((byte) => byte == 0)) ||
      (bytes[0] == 0x00 && bytes[1] == 0x64 && bytes[2] == 0xff);
  if (embedded) {
    final v4 = bytes.sublist(12);
    if (v4.take(3).every((byte) => byte == 0)) return false;
    return _arePublicIpv4Bytes(v4);
  }
  // Solo 2000::/3 es internet; lo demás es local, multidifusión o reservado.
  return (bytes[0] & 0xe0) == 0x20;
}

/// Identificador de emisora: `rb_<uuid>` (Radio Browser) o el del catálogo
/// propio. Sin puntos ni barras, para que un enlace compartido no pueda
/// cambiar la dirección que se consulta.
bool isValidStationId(String id) => _stationId.hasMatch(id);
final RegExp _stationId = RegExp(r'^[0-9A-Za-z_-]{1,80}$');

/// Identificador de un video o de una playlist de YouTube.
bool isValidYoutubeId(String id) => _youtubeId.hasMatch(id);
final RegExp _youtubeId = RegExp(r'^[0-9A-Za-z_-]{1,64}$');

/// Servidores de miniaturas de YouTube.
bool isYoutubeImageUrl(String url) {
  if (url.length > maxUrlLength) return false;
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty) {
    return false;
  }
  final host = uri.host.toLowerCase();
  return const [
    'ytimg.com',
    'ggpht.com',
    'googleusercontent.com',
  ].any((domain) => host == domain || host.endsWith('.$domain'));
}

/// Limpia un texto de fuera: quita los caracteres de control y los que
/// invierten la escritura (sirven para disfrazar nombres), junta los espacios
/// y lo corta en [maxLength].
String cleanExternalText(String input, {int maxLength = 120}) {
  var text = input;
  if (text.length > maxLength * 8) text = text.substring(0, maxLength * 8);
  text = text.replaceAll(_hidden, '').replaceAll(_spaces, ' ').trim();
  if (text.length <= maxLength) return text;
  var end = maxLength;
  // No cortar un emoji por la mitad.
  final last = text.codeUnitAt(end - 1);
  if (last >= 0xD800 && last <= 0xDBFF) end--;
  return text.substring(0, end).trimRight();
}

// Se conservan los espacios y saltos (los junta _spaces) y las uniones
// U+200C y U+200D, que usan los emojis y varios idiomas.
final RegExp _hidden = RegExp(
  r'[\u0000-\u0008\u000E-\u001F\u007F-\u009F'
  r'\u200B\u200E\u200F\u202A-\u202E\u2060-\u2069\uFEFF]',
);
final RegExp _spaces = RegExp(r'\s+');
