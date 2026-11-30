import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/account.dart';
import '../services/account_service.dart';
import 'music_provider.dart';
import 'radio_provider.dart';

enum SyncStatus {
  /// Sin sesión.
  off,
  syncing,
  synced,

  /// No se pudo sincronizar (por ejemplo, sin internet). Se reintenta con el
  /// siguiente cambio.
  error,
}

/// Cuenta de Google: inicio de sesión, perfil y sincronización de las
/// playlists y las radios favoritas con la nube.
///
/// Al iniciar sesión se juntan los datos de la cuenta con los del teléfono
/// sin perder nada. Después, cada cambio se sube a los pocos segundos y los
/// cambios hechos en otro teléfono llegan solos.
class AccountProvider extends ChangeNotifier {
  AccountProvider({
    required this._service,
    required this.radio,
    required this.music,
    this.uploadDelay = const Duration(seconds: 2),
  });

  final AccountService? _service;
  final RadioProvider radio;
  final MusicProvider music;
  final Duration uploadDelay;

  StreamSubscription<AccountUser?>? _userSubscription;
  StreamSubscription<CloudLibrary?>? _librarySubscription;
  Timer? _uploadTimer;

  /// Cambia en cada inicio o cierre de sesión: así se descarta lo que llegue
  /// tarde de una sesión anterior.
  int _session = 0;

  /// La última biblioteca que coincide con la nube (subida o recibida).
  String? _syncedData;

  /// Ya se juntaron los datos de la cuenta con los del teléfono. Hasta
  /// entonces nunca se sube nada, para no pisar lo que había en la nube.
  bool _merged = false;
  bool _merging = false;

  /// `false` si la app se compiló sin la configuración de Firebase: entonces
  /// no se muestra nada de la cuenta.
  bool get isAvailable => _service != null;

  AccountUser? _user;
  AccountUser? get user => _user;
  bool get isSignedIn => _user != null;

  UserProfile _profile = const UserProfile();
  UserProfile get profile => _profile;

  bool _busy = false;

  /// Abriendo el selector de cuentas, cerrando sesión o borrando la cuenta.
  bool get busy => _busy;

  SyncStatus _syncStatus = SyncStatus.off;
  SyncStatus get syncStatus => _syncStatus;

  DateTime? _lastSync;
  DateTime? get lastSync => _lastSync;

  /// Nombre para mostrar: el del perfil, o el de Google, o el correo.
  String get displayName {
    final name = _profile.fullName;
    if (name.isNotEmpty) return name;
    final google = _user?.displayName?.trim() ?? '';
    return google.isNotEmpty ? google : (_user?.email ?? '');
  }

  String get initials {
    final words = displayName.split(RegExp(r'[\s@.]+'))
      ..removeWhere((word) => word.isEmpty);
    return words.take(2).map((word) => word[0].toUpperCase()).join();
  }

  Uint8List? _customPhotoBytes;

  /// Foto elegida por el usuario (si eligió una).
  Uint8List? get customPhoto => _customPhotoBytes;

  /// Foto de la cuenta de Google.
  String? get googlePhotoUrl => _user?.photoUrl;

  /// Empieza a escuchar la sesión (la de la última vez se recupera sola).
  void start() {
    final service = _service;
    if (service == null || _userSubscription != null) return;
    _userSubscription = service.userChanges.listen(_onUserChanged);
  }

  void _onUserChanged(AccountUser? user) {
    if (user == _user) return;
    _stopSync();
    _user = user;
    _setProfile(const UserProfile());
    if (user == null) {
      _syncStatus = SyncStatus.off;
      notifyListeners();
      return;
    }
    _setProfile(UserProfile.fromGoogleName(user.displayName));
    notifyListeners();
    unawaited(_startSync(user, _session));
  }

  void _setProfile(UserProfile profile) {
    _profile = profile;
    final photo = profile.customPhoto;
    try {
      _customPhotoBytes = photo == null ? null : base64Decode(photo);
    } on FormatException {
      _customPhotoBytes = null;
    }
  }

  // ---------------------------------------------------------------------------
  // Iniciar y cerrar sesión
  // ---------------------------------------------------------------------------

  /// Abre el selector de cuentas de Google. Devuelve `false` si el usuario lo
  /// cerró sin elegir; lanza [AccountException] si falló.
  Future<bool> signIn() async {
    final service = _service;
    if (service == null || _busy) return false;
    _setBusy(true);
    try {
      final user = await service.signInWithGoogle();
      if (user == null) return false;
      _onUserChanged(user);
      return true;
    } finally {
      _setBusy(false);
    }
  }

  /// Cierra la sesión. Con [clearDevice] también quita las playlists y las
  /// favoritas de este teléfono (siguen en la cuenta).
  Future<void> signOut({bool clearDevice = false}) async {
    final service = _service;
    if (service == null || !isSignedIn) return;
    _setBusy(true);
    try {
      // Sin internet, Firestore guarda el cambio y lo sube al volver.
      await _flushUpload().timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
      _stopSync();
      await service.signOut();
      _onUserChanged(null);
      if (clearDevice) await _applyLibrary(const CloudLibrary());
    } finally {
      _setBusy(false);
    }
  }

  /// Borra la cuenta y todo lo guardado en la nube. Lo del teléfono se queda.
  Future<void> deleteAccount() async {
    final service = _service;
    if (service == null || !isSignedIn) return;
    _setBusy(true);
    try {
      // Sin sincronizar, para que nada vuelva a crear los datos borrados.
      _stopSync();
      await service.deleteAccount();
      _onUserChanged(null);
    } on Object {
      // Si no se pudo borrar, la sesión sigue abierta y sincronizando.
      final user = _user;
      if (user != null) unawaited(_startSync(user, _session));
      rethrow;
    } finally {
      _setBusy(false);
    }
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Perfil
  // ---------------------------------------------------------------------------

  Future<void> updateName({
    required String firstName,
    required String lastName,
  }) => _saveProfile(
    _profile.copyWith(firstName: _clean(firstName), lastName: _clean(lastName)),
  );

  /// Usa una foto propia (JPEG pequeño) en lugar de la de Google.
  Future<void> setCustomPhoto(Uint8List jpeg) =>
      _saveProfile(_profile.copyWith(customPhoto: () => base64Encode(jpeg)));

  /// Vuelve a la foto de la cuenta de Google.
  Future<void> useGooglePhoto() =>
      _saveProfile(_profile.copyWith(customPhoto: () => null));

  static String _clean(String name) {
    final trimmed = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    return trimmed.length > UserProfile.maxNameLength
        ? trimmed.substring(0, UserProfile.maxNameLength).trim()
        : trimmed;
  }

  Future<void> _saveProfile(UserProfile profile) async {
    final service = _service;
    final user = _user;
    if (service == null || user == null) return;
    final previous = _profile;
    _setProfile(profile);
    notifyListeners();
    try {
      await service.saveProfile(user, profile);
    } on Object {
      if (user == _user) {
        _setProfile(previous);
        notifyListeners();
      }
      rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Sincronización
  // ---------------------------------------------------------------------------

  CloudLibrary get _localLibrary => CloudLibrary(
    playlists: music.playlists,
    favorites: radio.favoriteStations,
  );

  Future<void> _startSync(AccountUser user, int session) async {
    final service = _service!;
    if (_merging) return;
    _merging = true;
    _syncStatus = SyncStatus.syncing;
    notifyListeners();
    radio.onLibraryChanged = _scheduleUpload;
    music.onLibraryChanged = _scheduleUpload;
    try {
      // El perfil: el guardado, o uno nuevo con los datos de Google.
      final saved = await service.loadProfile(user.uid);
      if (session != _session) return;
      if (saved == null) {
        await service.saveProfile(user, _profile);
      } else {
        _setProfile(saved);
      }

      // Las playlists y favoritas: se juntan las de la nube con las de aquí.
      final cloud = await service.loadLibrary(user.uid);
      if (session != _session) return;
      final local = _localLibrary;
      final merged = cloud == null
          ? local
          : CloudLibrary.merge(cloud: cloud, local: local);
      final data = merged.encode();
      if (data != local.encode()) await _applyLibrary(merged);
      _syncedData = data;
      _merged = true;
      // Firestore muestra enseguida lo que se está subiendo, así que la
      // escucha empieza con la biblioteca ya junta y no la pisa.
      final upload = cloud == null || data != cloud.encode()
          ? service.saveLibrary(user.uid, merged)
          : Future<void>.value();
      _librarySubscription = service
          .watchLibrary(user.uid)
          .listen(
            (remote) => _onRemoteLibrary(remote, session),
            onError: (Object error) => _onSyncError(error, session),
          );
      await upload;
      if (session != _session) return;
      _markSynced();
    } on Object catch (error) {
      // Se vuelve a intentar con el siguiente cambio.
      _onSyncError(error, session);
    } finally {
      if (session == _session) _merging = false;
    }
  }

  void _onRemoteLibrary(CloudLibrary? remote, int session) {
    if (session != _session || remote == null) return;
    final data = remote.encode();
    if (data == _syncedData) return;
    _syncedData = data;
    unawaited(_applyLibrary(remote));
    _markSynced();
  }

  void _scheduleUpload() {
    _uploadTimer?.cancel();
    _uploadTimer = Timer(uploadDelay, () => unawaited(_upload()));
  }

  /// Sube enseguida lo que estaba esperando.
  Future<void> _flushUpload() async {
    if (_uploadTimer?.isActive ?? false) {
      _uploadTimer!.cancel();
      await _upload();
    }
  }

  Future<void> _upload() async {
    final service = _service;
    final user = _user;
    if (service == null || user == null) return;
    final session = _session;
    if (!_merged) return _startSync(user, session);
    final library = _localLibrary;
    final data = library.encode();
    if (data == _syncedData) return;
    // Antes de subir: así el aviso de Firestore con este mismo cambio no se
    // toma como uno de otro teléfono.
    _syncedData = data;
    _syncStatus = SyncStatus.syncing;
    notifyListeners();
    try {
      await service.saveLibrary(user.uid, library);
      if (session != _session) return;
      _markSynced();
    } on Object catch (error) {
      _onSyncError(error, session);
    }
  }

  Future<void> _applyLibrary(CloudLibrary library) async {
    await music.replacePlaylists(library.playlists);
    await radio.replaceFavorites(library.favorites);
  }

  void _markSynced() {
    _syncStatus = SyncStatus.synced;
    _lastSync = DateTime.now();
    notifyListeners();
  }

  void _onSyncError(Object error, int session) {
    if (session != _session) return;
    debugPrint('No se pudo sincronizar la cuenta: $error');
    _syncStatus = SyncStatus.error;
    notifyListeners();
  }

  void _stopSync() {
    _session++;
    _uploadTimer?.cancel();
    _uploadTimer = null;
    unawaited(_librarySubscription?.cancel());
    _librarySubscription = null;
    _syncedData = null;
    _merged = false;
    _merging = false;
    if (radio.onLibraryChanged == _scheduleUpload) {
      radio.onLibraryChanged = null;
    }
    if (music.onLibraryChanged == _scheduleUpload) {
      music.onLibraryChanged = null;
    }
  }

  @override
  void dispose() {
    _stopSync();
    unawaited(_userSubscription?.cancel());
    super.dispose();
  }
}
