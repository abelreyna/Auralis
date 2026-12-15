import 'text_utils.dart';

/// Clave de comparación de una URL de stream: sin esquema, parámetros ni
/// barra final.
String stationStreamKey(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null) return url.trim().toLowerCase();
  var path = uri.path;
  while (path.endsWith('/') || path.endsWith(';')) {
    path = path.substring(0, path.length - 1);
  }
  final port = uri.hasPort ? ':${uri.port}' : '';
  return '${uri.host.toLowerCase()}$port$path';
}

const Set<String> _nameStopWords = {
  'radio',
  'fm',
  'am',
  'f',
  'm',
  'la',
  'el',
  'lima',
  'peru',
  'en',
  'vivo',
  'online',
  'de',
  'stereo',
  'estereo',
};

/// Frecuencias dentro de un nombre ya normalizado: "94.3", "620 am", "fm 95".
final RegExp _frequencyInName = RegExp(
  r'\b\d{2,4}[.,]\d{1,2}\b'
  r'|\b\d{2,4}\s*(?=(?:fm|am|mhz|khz)\b)'
  r'|\b(?:fm|am)\s*\d{2,4}\b',
);
final RegExp _separators = RegExp(r'[^a-z0-9]+');

/// Clave de comparación de un nombre: sin tildes, frecuencia, signos ni
/// palabras genéricas ("Radio Corazón (94.3 FM Lima)" → "corazon"). Los demás
/// números se conservan: "BBC Radio 1" y "BBC Radio 2" son distintas.
String stationNameKey(String name) =>
    normalizeText(name)
        .replaceAll(_frequencyInName, ' ')
        .split(_separators)
        .where((word) => word.isNotEmpty && !_nameStopWords.contains(word))
        .join(' ');
