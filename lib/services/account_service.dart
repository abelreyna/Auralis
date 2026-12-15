import '../models/account.dart';

/// Cuenta (de Google o de correo) y datos en la nube. La app usa [FirebaseAccountService];
/// las pruebas, uno falso.
abstract class AccountService {
  /// Avisa cada vez que se inicia o se cierra sesión (`null`: sin sesión).
  Stream<AccountUser?> get userChanges;

  AccountUser? get currentUser;

  /// Muestra el selector de cuentas de Google. Devuelve `null` si el usuario
  /// lo cerró sin elegir; lanza [AccountException] si falló.
  Future<AccountUser?> signInWithGoogle();

  /// Crea una cuenta con correo y contraseña, y envía el mensaje para
  /// confirmar el correo.
  Future<AccountUser> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
  });

  Future<AccountUser> signInWithEmail({
    required String email,
    required String password,
  });

  /// Vuelve a enviar el mensaje para confirmar el correo.
  Future<void> sendEmailVerification();

  /// Envía el mensaje para poner otra contraseña. No dice si el correo tiene
  /// cuenta, para que nadie lo averigüe por aquí.
  Future<void> sendPasswordReset(String email);

  /// Vuelve a leer la cuenta, por si ya se confirmó el correo.
  Future<AccountUser?> reloadUser();

  Future<void> signOut();

  /// Comprueba otra vez la identidad ([password] en las cuentas de correo; el
  /// selector de Google en las demás) y recién entonces borra el perfil, las
  /// playlists y las favoritas de la nube, y la cuenta.
  Future<void> deleteAccount({String? password});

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

  /// Google no reconoce la app (huella SHA-1 o ID de cliente sin registrar) o
  /// el registro con correo no está activado en Firebase.
  configuration,

  /// El usuario cerró el selector de Google sin confirmar.
  cancelled,

  /// El correo o la contraseña no son correctos.
  wrongCredentials,

  /// Ya hay una cuenta con ese correo.
  emailInUse,

  /// Firebase no acepta la contraseña.
  weakPassword,

  /// Demasiados intentos seguidos.
  tooManyAttempts,

  /// Cualquier otro error.
  unknown,
}
