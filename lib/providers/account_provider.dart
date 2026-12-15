import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/validators.dart';
import '../models/account.dart';
import '../services/account_service.dart';
import 'music_provider.dart';
import 'radio_provider.dart';

enum SyncStatus {
  /// Sin sesión.
  off,

  /// Falta confirmar el correo: todavía no se guardan las playlists en la nube.
  unverified,
  syncing,
  synced,

  /// No se pudo sincronizar (por ejemplo, sin internet). Se reintenta con el
  /// siguiente cambio.
  error,

  /// La biblioteca es más grande de lo que cabe en la cuenta.
  full,
}

/// Cuenta de Google o de correo: inicio de sesión, perfil y sincronización de las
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

  /// Datos escritos en el registro, hasta que se guardan en la cuenta.
  UserProfile? _newProfile;

  void _onUserChanged(AccountUser? user) {
    if (user == _user) return;
    final sameAccount = user != null && user.uid == _user?.uid;
    _stopSync();
    _user = user;
    if (sameAccount) {
      // Se confirmó el correo: el perfil es el mismo y ya se puede
      // sincronizar.
      notifyListeners();
      unawaited(_startSync(user, _session));
      return;
    }
    _setProfile(const UserProfile());
    if (user == null) {
      _syncStatus = SyncStatus.off;
      notifyListeners();
      return;
    }
    _setProfile(_newProfile ?? UserProfile.fromGoogleName(user.displayName));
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

  /// Crea una cuenta con correo. Los datos llegan ya comprobados por el
  /// formulario ([Validators]); aquí se comprueban otra vez.
  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required int age,
    required String password,
  }) async {
    final service = _service;
    if (service == null || _busy) return;
    final profile = _checkedProfile(firstName, lastName, age);
    final address = Validators.cleanEmail(email);
    final passwordError = Validators.newPassword(
      password,
      personal: [profile.firstName, profile.lastName, address],
    );
    if (Validators.email(address) != null || passwordError != null) {
      throw ArgumentError('Datos de registro no válidos');
    }
    _setBusy(true);
    _newProfile = profile;
    try {
      final user = await service.registerWithEmail(
        email: address,
        password: password,
        displayName: profile.fullName,
      );
      _verificationSentAt = DateTime.now();
      _onUserChanged(user);
    } finally {
      _newProfile = null;
      _setBusy(false);
    }
  }

  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final service = _service;
    if (service == null || _busy) return;
    _setBusy(true);
    try {
      _onUserChanged(
        await service.signInWithEmail(
          email: Validators.cleanEmail(email),
          password: password,
        ),
      );
    } finally {
      _setBusy(false);
    }
  }

  Future<void> sendPasswordReset(String email) async =>
      _service?.sendPasswordReset(Validators.cleanEmail(email));

  /// Hay sesión, pero falta confirmar el correo.
  bool get needsVerification => !(_user?.emailVerified ?? true);

  static const Duration resendDelay = Duration(seconds: 60);
  DateTime? _verificationSentAt;

  /// Cuánto falta para poder pedir otra vez el mensaje de confirmación.
  Duration get resendWait {
    final sent = _verificationSentAt;
    if (sent == null) return Duration.zero;
    final left = resendDelay - DateTime.now().difference(sent);
    return left.isNegative ? Duration.zero : left;
  }

  Future<void> resendVerification() async {
    if (!needsVerification || resendWait > Duration.zero) return;
    await _service?.sendEmailVerification();
    _verificationSentAt = DateTime.now();
    notifyListeners();
  }

  /// Mira si ya se confirmó el correo. Devuelve `true` si es así.
  Future<bool> checkVerification() async {
    if (!needsVerification) return isSignedIn;
    final user = await _service?.reloadUser();
    if (user == null || user.uid != _user?.uid) return false;
    _onUserChanged(user);
    return !needsVerification;
  }

  static UserProfile _checkedProfile(String first, String last, int? age) {
    final firstName = Validators.cleanName(first);
    final lastName = Validators.cleanName(last);
    if (Validators.name(firstName) != null ||
        Validators.name(lastName) != null ||
        (age != null && Validators.age('$age') != null)) {
      throw ArgumentError('Datos del perfil no válidos');
    }
    return UserProfile(firstName: firstName, lastName: lastName, age: age);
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
  Future<void> deleteAccount({String? password}) async {
    final service = _service;
    if (service == null || !isSignedIn) return;
    _setBusy(true);
    try {
      // Sin sincronizar, para que nada vuelva a crear los datos borrados.
      _stopSync();
      await service.deleteAccount(password: password);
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

  Future<void> updateProfile({
    required String firstName,
    required String lastName,
    int? age,
  }) async {
    final checked = _checkedProfile(firstName, lastName, age);
    await _saveProfile(
      _profile.copyWith(
        firstName: checked.firstName,
        lastName: checked.lastName,
        age: checked.age,
      ),
    );
  }

  /// Usa una foto propia (JPEG pequeño) en lugar de la de Google.
  Future<void> setCustomPhoto(Uint8List jpeg) async {
    final photo = base64Encode(jpeg);
    if (photo.length > UserProfile.maxPhotoLength) {
      throw ArgumentError('La foto es demasiado grande');
    }
    await _saveProfile(_profile.copyWith(customPhoto: () => photo));
  }

  /// Vuelve a la foto de la cuenta de Google.
  Future<void> useGooglePhoto() =>
      _saveProfile(_profile.copyWith(customPhoto: () => null));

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
      if (!user.emailVerified) {
        _syncStatus = SyncStatus.unverified;
        notifyListeners();
        // Quizá se confirmó con la app cerrada.
        unawaited(checkVerification().catchError((Object _) => false));
        return;
      }

      // Las playlists y favoritas: se juntan las de la nube con las de aquí.
      final cloud = await service.loadLibrary(user.uid);
      if (session != _session) return;
      final local = _localLibrary;
      final merged = cloud == null
          ? local
          : CloudLibrary.merge(cloud: cloud, local: local);
      final data = merged.encode();
      _checkSize(data);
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
    try {
      _checkSize(data);
    } on _LibraryTooLarge catch (error) {
      _onSyncError(error, session);
      return;
    }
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

  static void _checkSize(String data) {
    // Un carácter puede ocupar varios bytes: solo se cuentan si está cerca.
    if (data.length * 3 > AppConstants.maxLibraryBytes &&
        utf8.encode(data).length > AppConstants.maxLibraryBytes) {
      throw const _LibraryTooLarge();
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
    _syncStatus = error is _LibraryTooLarge
        ? SyncStatus.full
        : SyncStatus.error;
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

class _LibraryTooLarge implements Exception {
  const _LibraryTooLarge();

  @override
  String toString() => 'la biblioteca no cabe en la cuenta';
}
