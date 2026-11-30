/// País con radios en Radio Browser.
class RadioCountry {
  const RadioCountry({
    required this.code,
    required this.name,
    required this.stationCount,
  });

  /// Registro de `/json/countries` de Radio Browser.
  factory RadioCountry.fromRadioBrowser(Map<String, dynamic> json) =>
      RadioCountry(
        code: (json['iso_3166_1'] ?? '').toString().trim().toUpperCase(),
        name: (json['name'] ?? '').toString().trim(),
        stationCount: (json['stationcount'] as num?)?.toInt() ?? 0,
      );

  factory RadioCountry.fromJson(Map<String, dynamic> json) => RadioCountry(
        code: (json['code'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        stationCount: (json['stations'] as num?)?.toInt() ?? 0,
      );

  /// Código ISO de dos letras («PE», «US»).
  final String code;

  /// Nombre en inglés, como lo da Radio Browser. La app muestra el nombre en
  /// su idioma cuando el teléfono lo tiene.
  final String name;
  final int stationCount;

  bool get isValid => RegExp(r'^[A-Z]{2}$').hasMatch(code);

  Map<String, dynamic> toJson() =>
      {'code': code, 'name': name, 'stations': stationCount};
}
