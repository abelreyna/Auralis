import '../core/security.dart';
import '../core/station_classifier.dart';
import '../core/station_keys.dart';
import '../core/text_utils.dart';

/// Origen de una emisora dentro del catálogo híbrido.
enum StationSource { curated, radioBrowser }

/// Emisora de radio tal como la maneja la app.
///
/// Los nombres de los campos JSON siguen el formato de `radios_peru.json`
/// (`nombre`, `url_stream`, `es_destacada`...).
class Station {
  Station({
    required this.id,
    required this.nombre,
    required this.urlStream,
    this.frecuencia = '',
    this.region = '',
    this.genero = genreVariado,
    this.urlLogo = '',
    this.esDestacada = false,
    this.pais = '',
    this.source = StationSource.curated,
  });

  /// Crea una emisora desde el catálogo curado (`radios_peru.json`).
  factory Station.fromJson(
    Map<String, dynamic> json, {
    StationSource source = StationSource.curated,
  }) {
    String read(String key) => cleanExternalText((json[key] ?? '').toString());
    String readUrl(String key) => (json[key] ?? '').toString().trim();
    final genero = read('genero');
    return Station(
      id: read('id'),
      nombre: read('nombre'),
      frecuencia: read('frecuencia'),
      region: read('region'),
      genero: genero.isEmpty ? genreVariado : genero,
      urlStream: readUrl('url_stream'),
      urlLogo: _logo(readUrl('url_logo')),
      esDestacada: json['es_destacada'] == true,
      pais: _country(read('pais')),
      source: source,
    );
  }

  /// Convierte un registro de Radio Browser API al modelo propio, deduciendo
  /// región, género y frecuencia a partir de sus datos libres.
  factory Station.fromRadioBrowser(Map<String, dynamic> json) {
    String read(String key, {int maxLength = 120}) =>
        cleanExternalText((json[key] ?? '').toString(), maxLength: maxLength);
    String readUrl(String key) => (json[key] ?? '').toString().trim();
    final name = read('name');
    final resolved = readUrl('url_resolved');
    final country = read('countrycode').toUpperCase();
    return Station(
      id: 'rb_${read('stationuuid')}',
      nombre: name,
      frecuencia: extractFrequency(name),
      // Las regiones del Perú se reconocen por departamento; las de otros
      // países se muestran como vienen, salvo las abreviaturas conocidas.
      region: country.isEmpty || country == 'PE'
          ? inferRegion(read('state'))
          : cleanRegion(read('state'), country: country),
      genero: inferGenre(read('tags', maxLength: 400), name),
      urlStream: resolved.isNotEmpty ? resolved : readUrl('url'),
      urlLogo: _logo(readUrl('favicon')),
      pais: _country(country),
      source: StationSource.radioBrowser,
    );
  }

  /// Un logo con una dirección rara no impide escuchar la emisora: se muestran
  /// sus iniciales.
  static String _logo(String url) => isPublicWebUrl(url) ? url : '';

  static String _country(String code) =>
      RegExp(r'^[A-Z]{2}$').hasMatch(code) ? code : '';

  final String id;
  final String nombre;
  final String frecuencia;
  final String region;
  final String genero;
  final String urlStream;
  final String urlLogo;
  final bool esDestacada;

  /// Código del país («PE»), o vacío si no se sabe.
  final String pais;
  final StationSource source;

  /// Texto normalizado sobre el que se aplica el buscador.
  late final String searchKey = normalizeText(
    '$nombre $frecuencia $region $genero',
  );

  /// Claves para reconocer emisoras repetidas (`station_keys.dart`).
  late final String nameKey = stationNameKey(nombre);
  late final String streamKey = stationStreamKey(urlStream);

  /// Calcula ya los textos de arriba. Se llama en segundo plano, al leer el
  /// catálogo, para que buscar y unir listas sea inmediato.
  void prepare() {
    searchKey;
    nameKey;
    streamKey;
  }

  /// Línea secundaria que se muestra bajo el nombre ("89.7 FM · Lima").
  String get subtitle =>
      [frecuencia, region].where((part) => part.isNotEmpty).join(' · ');

  /// Una emisora sin identificador, nombre o URL reproducible se descarta. La
  /// dirección debe ser de internet, no de la red de la casa.
  bool get isValid =>
      isValidStationId(id) && nombre.isNotEmpty && isPublicWebUrl(urlStream);

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'frecuencia': frecuencia,
    'region': region,
    'genero': genero,
    'url_stream': urlStream,
    'url_logo': urlLogo,
    'es_destacada': esDestacada,
    if (pais.isNotEmpty) 'pais': pais,
  };

  @override
  bool operator ==(Object other) => other is Station && other.id == id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Station($id, $nombre)';
}
