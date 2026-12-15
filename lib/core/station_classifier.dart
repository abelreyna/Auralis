import 'text_utils.dart';

/// Género asignado cuando las etiquetas no permiten deducir uno concreto.
const String genreVariado = 'Variado';

/// Reglas para deducir el género a partir de las etiquetas de Radio Browser.
/// Se evalúan en orden: la primera que coincide gana.
const List<(String, List<String>)> _genreRules = [
  (
    'Noticias',
    [
      'news',
      'noticia',
      'informativ',
      'talk',
      'politic',
      'actualidad',
      'jornal',
    ],
  ),
  ('Deportes', ['sport', 'deporte', 'esporte', 'futbol', 'soccer']),
  (
    'Religiosa',
    [
      'christian',
      'cristian',
      'catholic',
      'catolic',
      'gospel',
      'evangel',
      'religio',
      'worship',
      'iglesia',
      'igreja',
      'biblic',
    ],
  ),
  ('Cumbia', ['cumbia', 'chicha', 'tropical']),
  ('Salsa', ['salsa', 'timba']),
  (
    'Folklore',
    [
      'folk',
      'huayno',
      'andina',
      'andino',
      'andean',
      'crioll',
      'afroperuan',
      'vals',
    ],
  ),
  (
    'Urbano',
    [
      'reggaeton',
      'regueton',
      'urban',
      'hip hop',
      'hip-hop',
      'hiphop',
      'trap',
      'dembow',
    ],
  ),
  ('Baladas', ['balada', 'romantic', 'bolero']),
  (
    'Clásica',
    [
      'classical',
      'clasica',
      'classica',
      'opera',
      'symphon',
      'orchestr',
      'baroque',
    ],
  ),
  ('Jazz', ['jazz', 'blues', 'swing', 'bossa']),
  ('Country', ['country', 'bluegrass', 'americana', 'sertanejo']),
  (
    'Rock & Pop',
    [
      'rock',
      'pop',
      'hits',
      'top 40',
      '80s',
      '90s',
      'oldies',
      'retro',
      'alternative',
      'indie',
    ],
  ),
  (
    'Latina',
    [
      'latin',
      'regional mexican',
      'mexican',
      'ranchera',
      'grupera',
      'norten',
      'merengue',
      'bachata',
      'mariachi',
    ],
  ),
  (
    'Electrónica',
    ['electronic', 'electro', 'dance', 'house', 'techno', 'trance', 'edm'],
  ),
];

/// Departamentos del Perú y las ciudades o provincias con las que suelen
/// aparecer en el campo `state` de Radio Browser.
const Map<String, List<String>> _regionKeywords = {
  'Amazonas': ['amazonas', 'chachapoyas', 'bagua', 'jumbilla'],
  'Áncash': ['ancash', 'huaraz', 'chimbote', 'casma', 'huarmey'],
  'Apurímac': ['apurimac', 'abancay', 'andahuaylas', 'chalhuanca'],
  'Arequipa': ['arequipa', 'camana', 'mollendo'],
  'Ayacucho': ['ayacucho', 'huamanga', 'huanta'],
  'Cajamarca': ['cajamarca', 'jaen', 'chota'],
  'Callao': ['callao'],
  'Cusco': ['cusco', 'cuzco', 'quillabamba', 'sicuani'],
  'Huancavelica': ['huancavelica'],
  'Huánuco': ['huanuco', 'tingo maria'],
  'Ica': ['ica', 'chincha', 'pisco', 'nazca', 'nasca'],
  'Junín': ['junin', 'huancayo', 'tarma', 'jauja', 'la merced', 'satipo'],
  'La Libertad': [
    'la libertad',
    'trujillo',
    'chepen',
    'pacasmayo',
    'huamachuco',
  ],
  'Lambayeque': ['lambayeque', 'chiclayo', 'ferrenafe'],
  'Lima': ['lima', 'barranca', 'huacho', 'canete', 'huaral', 'chancay'],
  'Loreto': ['loreto', 'iquitos', 'yurimaguas'],
  'Madre de Dios': ['madre de dios', 'puerto maldonado'],
  'Moquegua': ['moquegua', 'ilo'],
  'Pasco': ['pasco', 'oxapampa'],
  'Piura': ['piura', 'sullana', 'talara', 'paita'],
  'Puno': ['puno', 'juliaca', 'azangaro'],
  'San Martín': [
    'san martin',
    'tarapoto',
    'moyobamba',
    'uchiza',
    'juanjui',
    'rioja',
  ],
  'Tacna': ['tacna', 'tarata'],
  'Tumbes': ['tumbes'],
  'Ucayali': ['ucayali', 'pucallpa'],
};

/// Las palabras clave de región se buscan como palabras completas para que,
/// por ejemplo, "ica" no coincida dentro de "música".
final Map<String, List<RegExp>> _regionPatterns = {
  for (final entry in _regionKeywords.entries)
    entry.key: [
      for (final keyword in entry.value)
        RegExp('\\b${RegExp.escape(keyword)}\\b'),
    ],
};

/// Deduce el género principal de una emisora a partir de sus etiquetas y su
/// nombre. Devuelve [genreVariado] si no hay coincidencias.
String inferGenre(String tags, String name) {
  final text = normalizeText('$tags $name');
  for (final (genre, keywords) in _genreRules) {
    if (keywords.any(text.contains)) return genre;
  }
  return genreVariado;
}

/// Deduce el departamento del Perú a partir del texto libre del campo
/// `state` de Radio Browser. Devuelve una cadena vacía si no lo reconoce.
String inferRegion(String state) {
  final text = normalizeText(state);
  if (text.isEmpty) return '';
  for (final entry in _regionPatterns.entries) {
    if (entry.value.any((pattern) => pattern.hasMatch(text))) return entry.key;
  }
  return '';
}

/// Estados de Alemania con su abreviatura oficial. En Radio Browser aparecen a
/// veces con el nombre y a veces solo con la abreviatura («SN»).
const Map<String, String> _germanStates = {
  'BB': 'Brandenburg',
  'BE': 'Berlin',
  'BW': 'Baden-Württemberg',
  'BY': 'Bayern',
  'HB': 'Bremen',
  'HE': 'Hessen',
  'HH': 'Hamburg',
  'MV': 'Mecklenburg-Vorpommern',
  'NI': 'Niedersachsen',
  'NW': 'Nordrhein-Westfalen',
  'RP': 'Rheinland-Pfalz',
  'SH': 'Schleswig-Holstein',
  'SL': 'Saarland',
  'SN': 'Sachsen',
  'ST': 'Sachsen-Anhalt',
  'TH': 'Thüringen',
};

/// Cada estado alemán, por su nombre y por su abreviatura, con el texto que se
/// muestra: «Sachsen (SN)». Así ambas formas quedan en un solo filtro.
final Map<String, String> _germanStateLabels = {
  for (final MapEntry(key: code, value: name) in _germanStates.entries) ...{
    normalizeText(code): '$name ($code)',
    normalizeText(name): '$name ($code)',
  },
  'nrw': 'Nordrhein-Westfalen (NW)',
};

/// Región de una emisora de otro país: el campo `state` de Radio Browser
/// sin espacios de más y, si viene todo en mayúsculas o minúsculas, con
/// mayúscula inicial. Se descarta si parece una dirección o un texto largo.
/// Los estados de Alemania ([country] «DE») llevan nombre y abreviatura; una
/// abreviatura desconocida se descarta, porque no le dice nada al usuario.
String cleanRegion(String state, {String country = ''}) {
  final text = state.trim().replaceAll(_spaces, ' ');
  if (country == 'DE') {
    final code = text.replaceFirst(_germanPrefix, '');
    final label = _germanStateLabels[normalizeText(code)];
    if (label != null) return label;
    if (code.length <= 3) return '';
  }
  if (text.isEmpty || text.length > 30 || _digit.hasMatch(text)) {
    return '';
  }
  if (text != text.toUpperCase() && text != text.toLowerCase()) return text;
  return text
      .toLowerCase()
      .split(' ')
      .map(
        (word) =>
            word.isEmpty ? word : word[0].toUpperCase() + word.substring(1),
      )
      .join(' ');
}

final RegExp _spaces = RegExp(r'\s+');
final RegExp _digit = RegExp(r'\d');
final RegExp _germanPrefix = RegExp('^DE-', caseSensitive: false);
final RegExp _frequencyPattern = RegExp(
  r'(\d{2,4}(?:[.,]\d)?)\s*(fm|am)\b',
  caseSensitive: false,
);

/// Extrae la frecuencia ("89.7 FM", "620 AM") del nombre de la emisora si la
/// incluye.
String extractFrequency(String name) {
  final match = _frequencyPattern.firstMatch(name);
  if (match == null) return '';
  final number = match.group(1)!.replaceAll(',', '.');
  return '$number ${match.group(2)!.toUpperCase()}';
}
