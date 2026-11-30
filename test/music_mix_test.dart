import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:auralis/models/music_mix.dart';

void main() {
  test(
    'el catálogo empaquetado: cada mix tiene varias playlists oficiales',
    () {
      final mixes = parseMixesJson(
        File('assets/data/musica_peru.json').readAsStringSync(),
      );
      expect(mixes.length, greaterThanOrEqualTo(9));
      expect(mixes.map((m) => m.id).toSet(), hasLength(mixes.length));
      for (final mix in mixes) {
        expect(mix.playlistIds.length, greaterThanOrEqualTo(2), reason: mix.id);
        // La búsqueda queda de respaldo para versiones anteriores de la app.
        expect(mix.query, isNotEmpty, reason: mix.id);
        expect(mix.description, isNotEmpty, reason: mix.id);
        for (final id in mix.playlistIds) {
          expect(
            id,
            matches(RegExp(r'^PL[\w-]{11,32}$')),
            reason: '${mix.id}: $id',
          );
        }
      }
      // Ninguna playlist está en dos mixes.
      final all = [for (final mix in mixes) ...mix.playlistIds];
      expect(all.toSet(), hasLength(all.length));
    },
  );

  test('fromJson junta «fuentes» y «playlist_id» sin repetir', () {
    final mix = MusicMix.fromJson({
      'id': 'mix',
      'titulo': 'Mix',
      'fuentes': ['PLuno', ' PLdos ', '', 'PLuno'],
      'playlist_id': 'PLdos',
      'color': '#FF8A3D',
    });
    expect(mix.playlistIds, ['PLuno', 'PLdos']);
    expect(mix.isValid, isTrue);
    expect(mix.color.toARGB32(), 0xFFFF8A3D);

    // Sin playlists ni búsqueda no sirve.
    expect(MusicMix.fromJson({'id': 'x', 'titulo': 'X'}).isValid, isFalse);
    expect(
      MusicMix.fromJson({'id': 'x', 'titulo': 'X', 'consulta': 'salsa'})
          .isValid,
      isTrue,
    );
  });
}
