import '../models/account.dart';

/// Cuenta de Google y datos en la nube. La app usa [FirebaseAccountService];
/// las pruebas, uno falso.
abstract class AccountService {
  /// Avisa cada vez que se inicia o se cierra sesión (`null`: sin sesión).
  Stream<AccountUser?> get userChanges;

  AccountUser? get currentUser;

  /// Muestra el selector de cuentas de Google. Devuelve `null` si el usuario
  /// lo cerró sin elegir; lanza [AccountException] si falló.
  Future<AccountUser?> signInWithGoogle();

  Future<void> signOut();

  /// Borra el perfil, las playlists y las favoritas guardadas en la nube, y
  /// después la cuenta de Auralis. Puede pedir elegir la cuenta otra vez.
  Future<void> deleteAccount();

  Future<UserProfile?> loadProfile(String uid);

  Future<void> saveProfile(AccountUser user, UserProfile profile);

  Future<CloudLibrary?> loadLibrary(String uid);

  Future<void> saveLibrary(String uid, CloudLibrary library);

  /// Cambios de la biblioteca hechos desde otros teléfonos.
  Stream<CloudLibrary?> watchLibrary(String uid);
}

/// Algo falló al hablar con Google o con la nube.
class AccountException implements Exception {
  const AccountException(this.reason, [this.details]);

  final AccountError reason;
  final Object? details;

  @override
  String toString() => 'AccountException($reason, $details)';
}

enum AccountError {
  /// Sin conexión a internet.
  network,

  /// Google no reconoce la app (huella SHA-1 o ID de cliente sin registrar).
  configuration,

  /// Cualquier otro error.
  unknown,
}
