import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

/// Respuesta guardada y cuándo se guardó.
class CacheEntry {
  const CacheEntry({required this.savedAt, required this.body});

  final DateTime savedAt;
  final String body;

  /// Se guardó hace menos de [ttl]. Una fecha futura (se cambió la hora del
  /// teléfono) no cuenta como reciente.
  bool isFresh(DateTime now, Duration ttl) {
    final age = now.difference(savedAt);
    return !age.isNegative && age < ttl;
  }
}

/// Caché de respuestas de internet. Todo lo que contiene se puede volver a
/// descargar: los datos del usuario nunca van aquí.
abstract interface class CacheStore {
  Future<CacheEntry?> read(String key);
  Future<void> write(String key, String body, {DateTime? savedAt});
}

/// Caché en memoria (pruebas, o si el teléfono no deja escribir en disco).
class MemoryCacheStore implements CacheStore {
  MemoryCacheStore({this.maxEntries = 100});

  final int maxEntries;
  final Map<String, CacheEntry> _entries = {};

  @override
  Future<CacheEntry?> read(String key) async => _entries[key];

  @override
  Future<void> write(String key, String body, {DateTime? savedAt}) async {
    _entries
      ..remove(key)
      ..[key] = CacheEntry(savedAt: savedAt ?? DateTime.now(), body: body);
    while (_entries.length > maxEntries) {
      _entries.remove(_entries.keys.first);
    }
  }
}

/// Caché en archivos, uno por respuesta, en la carpeta de caché de la app:
/// Android la puede vaciar si falta espacio y no entra en la copia de
/// seguridad. Así no hay que leer todo al abrir la app.
class FileCacheStore implements CacheStore {
  FileCacheStore(
    this.directory, {
    this.maxFiles = 300,
    this.maxBytes = 25 * 1024 * 1024,
  });

  /// Con límites: cuando se pasan, se borran primero las más antiguas.
  final Directory directory;
  final int maxFiles;
  final int maxBytes;

  int _writes = 0;

  /// Nombre de archivo de una clave (FNV-1a de 64 bits). La clave completa va
  /// dentro del archivo, por si dos dieran el mismo nombre.
  File _file(String key) {
    var hash = 0xcbf29ce484222325;
    for (final byte in utf8.encode(key)) {
      hash = (hash ^ byte) * 0x100000001b3;
    }
    final name = hash.toUnsigned(64).toRadixString(16).padLeft(16, '0');
    return File('${directory.path}/$name.cache');
  }

  @override
  Future<CacheEntry?> read(String key) async {
    try {
      final file = _file(key);
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      final end = content.indexOf('\n');
      if (end < 0) return null;
      final header = jsonDecode(content.substring(0, end));
      if (header case {'k': final String saved, 't': final int time}
          when saved == key) {
        return CacheEntry(
          savedAt: DateTime.fromMillisecondsSinceEpoch(time),
          body: content.substring(end + 1),
        );
      }
    } on Object {
      // Archivo dañado o sin permiso: se descarga otra vez.
    }
    return null;
  }

  @override
  Future<void> write(String key, String body, {DateTime? savedAt}) async {
    if (body.length > maxBytes ~/ 4) return;
    try {
      await directory.create(recursive: true);
      final header = jsonEncode({
        'k': key,
        't': (savedAt ?? DateTime.now()).millisecondsSinceEpoch,
      });
      final file = _file(key);
      // Primero un archivo aparte: si la app se cierra a mitad, la copia
      // anterior queda intacta.
      final partial = File('${file.path}.${_writes++}.tmp');
      await partial.writeAsString('$header\n$body', flush: true);
      await partial.rename(file.path);
      if (_writes % 20 == 1) await prune();
    } on Object catch (error) {
      debugPrint('No se pudo guardar en la caché: $error');
    }
  }

  /// Borra lo más antiguo hasta volver a los límites.
  @visibleForTesting
  Future<void> prune() async {
    final files = <(File, FileStat)>[];
    await for (final entity in directory.list()) {
      if (entity is! File) continue;
      final stat = await entity.stat();
      // Restos de una escritura interrumpida.
      if (entity.path.endsWith('.tmp') &&
          DateTime.now().difference(stat.modified).inMinutes > 5) {
        await entity.delete();
        continue;
      }
      files.add((entity, stat));
    }
    files.sort((a, b) => a.$2.modified.compareTo(b.$2.modified));
    var count = files.length;
    var bytes = files.fold(0, (total, file) => total + file.$2.size);
    for (final (file, stat) in files) {
      if (count <= maxFiles && bytes <= maxBytes) break;
      await file.delete();
      count--;
      bytes -= stat.size;
    }
  }
}
