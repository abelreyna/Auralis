import 'dart:convert';

import '../core/security.dart';
import '../core/validators.dart';
import 'playlist.dart';
import 'station_model.dart';

/// Cuenta (de Google o de correo) con la que se inició sesión.
class AccountUser {
  const AccountUser({
    required this.uid,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.createdAt,
    this.emailVerified = true,
    this.usesPassword = false,
  });

  final String uid;
  final String email;
  final String? displayName;

  /// Foto de la cuenta de Google.
  final String? photoUrl;

  /// Cuándo se creó la cuenta en Auralis («Miembro desde»).
  final DateTime? createdAt;

  /// El usuario demostró que el correo es suyo. Hasta entonces no se
  /// sincroniza nada. Las cuentas de Google ya vienen comprobadas.
  final bool emailVerified;

  /// Se registró con correo y contraseña.
  final bool usesPassword;

  @override
  bool operator ==(Object other) =>
      other is AccountUser &&
      other.uid == uid &&
      other.emailVerified == emailVerified;

  @override
  int get hashCode => Object.hash(uid, emailVerified);
}

/// Perfil que el usuario puede editar: nombre, apellido, edad y foto.
class UserProfile {
  const UserProfile({
    this.firstName = '',
    this.lastName = '',
    this.age,
    this.customPhoto,
  });

  /// Perfil inicial con el nombre de la cuenta de Google: la primera palabra
  /// es el nombre y el resto, el apellido.
  factory UserProfile.fromGoogleName(String? displayName) {
    final parts = (displayName ?? '').trim().split(RegExp(r'\s+'))
      ..removeWhere((part) => part.isEmpty);
    if (parts.isEmpty) return const UserProfile();
    String cut(String text) =>
        cleanExternalText(text, maxLength: Validators.maxNameLength);
    return UserProfile(
      firstName: cut(parts.first),
      lastName: cut(parts.skip(1).join(' ')),
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final photo = json['customPhoto'];
    final age = json['age'];
    String name(String key) => cleanExternalText(
      (json[key] ?? '').toString(),
      maxLength: Validators.maxNameLength,
    );
    return UserProfile(
      firstName: name('firstName'),
      lastName: name('lastName'),
      age: age is int && age >= Validators.minAge && age <= Validators.maxAge
          ? age
          : null,
      customPhoto:
          photo is String && photo.isNotEmpty && photo.length <= maxPhotoLength
          ? photo
          : null,
    );
  }

  /// Tamaño máximo de la foto propia, en caracteres de base64 (unos 300 KB).
  static const int maxPhotoLength = 400 * 1000;

  final String firstName;
  final String lastName;

  /// Edad en años. `null` si no la dio (cuentas de Google).
  final int? age;

  /// Foto elegida por el usuario, en JPEG pequeño codificado en base64. Si no
  /// hay, se usa la de Google.
  final String? customPhoto;

  String get fullName => '$firstName $lastName'.trim();

  UserProfile copyWith({
    String? firstName,
    String? lastName,
    int? age,
    String? Function()? customPhoto,
  }) => UserProfile(
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    age: age ?? this.age,
    customPhoto: customPhoto == null ? this.customPhoto : customPhoto(),
  );

  Map<String, dynamic> toJson() => {
    'firstName': firstName,
    'lastName': lastName,
    'age': ?age,
    'customPhoto': customPhoto,
  };
}

/// Lo que se guarda en la nube: las playlists y las radios favoritas.
class CloudLibrary {
  const CloudLibrary({this.playlists = const [], this.favorites = const []});

  /// Lee el texto guardado en Firestore. Si está dañado devuelve `null`.
  static CloudLibrary? decode(String? data) {
    if (data == null || data.isEmpty) return null;
    try {
      final json = jsonDecode(data);
      if (json is! Map<String, dynamic>) return null;
      List<Map<String, dynamic>> list(String key) {
        final value = json[key];
        return value is List
            ? value.whereType<Map<String, dynamic>>().toList()
            : const [];
      }

      return CloudLibrary(
        playlists: list('playlists')
            .map(Playlist.fromJson)
            .where((playlist) => playlist.id.isNotEmpty)
            .toList(),
        favorites: list('favorites')
            .map(Station.fromJson)
            .where((station) => station.isValid)
            .toList(),
      );
    } on FormatException {
      return null;
    }
  }

  final List<Playlist> playlists;
  final List<Station> favorites;

  bool get isEmpty => playlists.isEmpty && favorites.isEmpty;

  int get songCount =>
      playlists.fold(0, (total, playlist) => total + playlist.songs.length);

  /// Texto que se guarda en Firestore. Se compara tal cual para saber si algo
  /// cambió.
  String encode() => jsonEncode({
    'playlists': playlists.map((playlist) => playlist.toJson()).toList(),
    'favorites': favorites.map((station) => station.toJson()).toList(),
  });

  /// Une lo que ya estaba en la cuenta con lo de este teléfono, sin perder
  /// nada: primero lo de la nube y después lo que solo existía aquí. Las
  /// playlists con el mismo id juntan sus canciones.
  static CloudLibrary merge({
    required CloudLibrary cloud,
    required CloudLibrary local,
  }) {
    final localById = {
      for (final playlist in local.playlists) playlist.id: playlist,
    };
    final cloudIds = {for (final playlist in cloud.playlists) playlist.id};
    final playlists = [
      for (final playlist in cloud.playlists)
        if (localById[playlist.id] case final mine?)
          playlist.copyWith(
            songs: [
              ...playlist.songs,
              ...mine.songs.where((song) => !playlist.songs.contains(song)),
            ],
          )
        else
          playlist,
      ...local.playlists.where((playlist) => !cloudIds.contains(playlist.id)),
    ];
    final favorites = [
      ...cloud.favorites,
      ...local.favorites.where((station) => !cloud.favorites.contains(station)),
    ];
    return CloudLibrary(playlists: playlists, favorites: favorites);
  }
}
