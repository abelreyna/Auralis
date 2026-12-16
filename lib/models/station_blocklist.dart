import 'dart:convert';

import '../core/station_keys.dart';
import 'station_model.dart';

/// Emisoras retiradas de Auralis, por ejemplo porque su dueño lo pidió
/// (`emisoras_bloqueadas.json` en GitHub). Una emisora se puede retirar por:
///
/// - `ids`: su identificador (`rb_<uuid>` o el del catálogo propio);
/// - `nombres`: su nombre completo, en cualquier país (sin importar
///   mayúsculas ni tildes);
/// - `servidores`: el servidor de su transmisión, con sus subdominios.
class StationBlocklist {
  const StationBlocklist({
    this.ids = const {},
    this.names = const {},
    this.hosts = const {},
  });

  /// Lee el archivo. `null` si está dañado, para seguir usando la copia
  /// anterior en lugar de mostrar otra vez lo retirado.
  static StationBlocklist? parse(String body) {
    try {
      final json = jsonDecode(body);
      if (json is! Map<String, dynamic>) return null;
      Set<String> read(String key, String Function(String) clean) => {
        if (json[key] case final List<dynamic> list)
          for (final value in list.whereType<String>())
            if (clean(value) case final text when text.isNotEmpty) text,
      };
      return StationBlocklist(
        ids: read('ids', (text) => text.trim()),
        names: read('nombres', stationNameKey),
        hosts: read('servidores', (text) => text.trim().toLowerCase()),
      );
    } on FormatException {
      return null;
    }
  }

  final Set<String> ids;
  final Set<String> names;
  final Set<String> hosts;

  bool get isEmpty => ids.isEmpty && names.isEmpty && hosts.isEmpty;

  bool blocks(Station station) {
    if (isEmpty) return false;
    if (ids.contains(station.id) || names.contains(station.nameKey)) {
      return true;
    }
    if (hosts.isEmpty) return false;
    final host = Uri.tryParse(station.urlStream)?.host.toLowerCase() ?? '';
    return hosts.any(
      (blocked) => host == blocked || host.endsWith('.$blocked'),
    );
  }
}
