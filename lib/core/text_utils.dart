const Map<String, String> _accents = {
  'áàäâã': 'a',
  'éèëê': 'e',
  'íìïî': 'i',
  'óòöôõ': 'o',
  'úùüû': 'u',
  'ñ': 'n',
  'ç': 'c',
};

/// Letra sin tilde de cada código, para no comparar textos carácter por
/// carácter: esta función se usa miles de veces al cargar un catálogo.
final Map<int, int> _plain = {
  for (final MapEntry(:key, :value) in _accents.entries)
    for (final unit in key.codeUnits) unit: value.codeUnitAt(0),
};

/// Pasa el texto a minúsculas y le quita las tildes para comparar sin
/// importar cómo lo escribió el usuario ("Áncash" == "ancash").
String normalizeText(String input) {
  final lower = input.toLowerCase().trim();
  List<int>? units;
  for (var i = 0; i < lower.length; i++) {
    final unit = lower.codeUnitAt(i);
    if (unit < 0x80) continue;
    final plain = _plain[unit];
    if (plain == null) continue;
    (units ??= List.of(lower.codeUnits))[i] = plain;
  }
  // La mayoría de los nombres no lleva tildes: no hace falta copiar nada.
  return units == null ? lower : String.fromCharCodes(units);
}

/// Compara dos textos ignorando mayúsculas y tildes, útil para ordenar
/// alfabéticamente nombres en español.
int compareNormalized(String a, String b) =>
    normalizeText(a).compareTo(normalizeText(b));
