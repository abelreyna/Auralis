import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/station_model.dart';
import 'security.dart';

/// Logos corregidos para las radios de Radio Browser que no lo traen o lo
/// tienen roto (`assets/data/logos_radios.json`). Se actualizan desde GitHub
/// sin publicar otra versión de la app.
abstract final class StationLogos {
  static final ValueNotifier<Map<String, String>> corrections = ValueNotifier(
    const {},
  );

  /// Logo que se muestra de una emisora; vacío si no tiene.
  static String urlFor(Station station) =>
      corrections.value[station.id] ?? station.urlLogo;

  /// Lee `{"id de la emisora": "dirección del logo"}` sin las entradas
  /// inválidas. Devuelve un mapa vacío si el texto está dañado.
  static Map<String, String> parse(String body) {
    try {
      if (jsonDecode(body) case final Map<String, dynamic> json) {
        return {
          for (final MapEntry(:key, :value) in json.entries)
            if (value is String &&
                isValidStationId(key) &&
                isPublicWebUrl(value))
              key: value,
        };
      }
    } on FormatException {
      // Se usan los logos de Radio Browser.
    }
    return const {};
  }
}
