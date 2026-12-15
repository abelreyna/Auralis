import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../l10n/l10n.dart';
import '../models/account.dart';
import 'account_service.dart';

/// Datos del proyecto de Firebase. Se pasan al compilar con
/// `--dart-define-from-file=firebase_config.json` (archivo que no se sube a
/// GitHub; `firebase_config.example.json` muestra sus campos). Sin ellos la
/// app funciona igual, pero sin cuenta.
abstract final class FirebaseConfig {
  static const String apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const String projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  /// ID del cliente web de OAuth: Google lo exige para entregar el token con
  /// el que se inicia sesión en Firebase.
  static const String webClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// Firebase App Check: demuestra a Firebase y al servidor propio que las
  /// peticiones salen de la app instalada desde Google Play, no de un programa
  /// que la imita. Se activa cuando la app ya está registrada en la consola.
  static const bool appCheck = bool.fromEnvironment('FIREBASE_APP_CHECK');

  static bool get isConfigured => [
    apiKey,
    appId,
    senderId,
    projectId,
    webClientId,
  ].every((value) => value.isNotEmpty);
}

/// Cuenta de Google o de correo con Firebase Authentication y datos en Cloud Firestore:
///
/// - `users/{uid}`: perfil (nombre, apellido, edad, correo y foto).
/// - `users/{uid}/library/main`: playlists y radios favoritas.
///
/// Las reglas de `firestore.rules` solo dejan a cada usuario leer y escribir
/// lo suyo.
class FirebaseAccountService implements AccountService {
  FirebaseAccountService._(this._auth, this._db);

  /// Inicia Firebase y Google Sign-In. Devuelve `null` si la app se compiló
  /// sin la configuración o si no se pudo iniciar.
  static Future<FirebaseAccountService?> create() async {
    if (!FirebaseConfig.isConfigured) return null;
    try {
      final app = await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: FirebaseConfig.apiKey,
          appId: FirebaseConfig.appId,
          messagingSenderId: FirebaseConfig.senderId,
          projectId: FirebaseConfig.projectId,
        ),
      );
      if (FirebaseConfig.appCheck) {
        // Si falla, las cuentas siguen: solo faltará la prueba de origen.
        try {
          await FirebaseAppCheck.instance.activate();
          _appCheckActive = true;
        } on Object catch (error) {
          debugPrint('App Check no se pudo activar: $error');
        }
      }
      await GoogleSignIn.instance.initialize(
        serverClientId: FirebaseConfig.webClientId,
      );
      return FirebaseAccountService._(
        FirebaseAuth.instanceFor(app: app),
        FirebaseFirestore.instanceFor(app: app),
      );
    } on Object catch (error, stack) {
      debugPrint('Firebase no se pudo iniciar: $error\n$stack');
      return null;
    }
  }

  static bool _appCheckActive = false;

  /// Prueba de App Check para el servidor propio, o `null` si no está activo.
  static Future<String?> appCheckToken() async {
    if (!_appCheckActive) return null;
    try {
      return await FirebaseAppCheck.instance.getToken();
    } on Object catch (error) {
      debugPrint('Sin prueba de App Check: $error');
      return null;
    }
  }

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _profileDoc(String uid) =>
      _db.collection('users').doc(uid);

  DocumentReference<Map<String, dynamic>> _libraryDoc(String uid) =>
      _profileDoc(uid).collection('library').doc('main');

  @override
  Stream<AccountUser?> get userChanges =>
      _auth.authStateChanges().map(_toAccountUser);

  @override
  AccountUser? get currentUser => _toAccountUser(_auth.currentUser);

  AccountUser? _toAccountUser(User? user) {
    if (user == null) return null;
    final google = user.providerData
        .where((info) => info.providerId == GoogleAuthProvider.PROVIDER_ID)
        .firstOrNull;
    return AccountUser(
      uid: user.uid,
      email: user.email ?? google?.email ?? '',
      displayName: user.displayName ?? google?.displayName,
      photoUrl: _largerPhoto(user.photoURL ?? google?.photoURL),
      createdAt: user.metadata.creationTime,
      emailVerified: user.emailVerified || google != null,
      usesPassword:
          google == null &&
          user.providerData.any(
            (info) => info.providerId == EmailAuthProvider.PROVIDER_ID,
          ),
    );
  }

  /// Google entrega la foto de 96 px; se pide una de 256 px para el perfil.
  static String? _largerPhoto(String? url) =>
      url?.replaceFirst(RegExp(r'=s\d+-c$'), '=s256-c');

  @override
  Future<AccountUser?> signInWithGoogle() async {
    final credential = await _googleCredential();
    if (credential == null) return null;
    try {
      final result = await _auth.signInWithCredential(credential);
      return _toAccountUser(result.user);
    } on FirebaseAuthException catch (error) {
      throw _authError(error);
    }
  }

  /// Muestra el selector de cuentas de Google. `null` si se cerró sin elegir.
  Future<AuthCredential?> _googleCredential() async {
    try {
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AccountException(AccountError.configuration, 'sin idToken');
      }
      return GoogleAuthProvider.credential(idToken: idToken);
    } on GoogleSignInException catch (error) {
      switch (error.code) {
        case GoogleSignInExceptionCode.canceled:
        case GoogleSignInExceptionCode.interrupted:
          return null;
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
          throw AccountException(AccountError.configuration, error);
        default:
          final text = '${error.description}'.toLowerCase();
          throw AccountException(
            text.contains('network')
                ? AccountError.network
                : AccountError.unknown,
            error,
          );
      }
    }
  }

  AccountException _authError(FirebaseAuthException error) =>
      AccountException(switch (error.code) {
        'network-request-failed' => AccountError.network,
        'invalid-credential' ||
        'operation-not-allowed' ||
        'app-not-authorized' => AccountError.configuration,
        _ => AccountError.unknown,
      }, error);

  /// Errores de las cuentas con correo. «No existe» y «contraseña incorrecta»
  /// dan el mismo aviso, para no revelar qué correos tienen cuenta.
  AccountException _emailError(FirebaseAuthException error) =>
      AccountException(switch (error.code.toLowerCase()) {
        'network-request-failed' => AccountError.network,
        'operation-not-allowed' ||
        'app-not-authorized' => AccountError.configuration,
        'wrong-password' ||
        'user-not-found' ||
        'invalid-credential' ||
        'invalid-login-credentials' ||
        'invalid-email' ||
        'user-disabled' ||
        'user-mismatch' => AccountError.wrongCredentials,
        'email-already-in-use' => AccountError.emailInUse,
        'weak-password' ||
        'password-does-not-meet-requirements' => AccountError.weakPassword,
        'too-many-requests' => AccountError.tooManyAttempts,
        _ => AccountError.unknown,
      }, error.code);

  /// Los mensajes de Firebase llegan en el idioma de la app.
  Future<void> _useAppLanguage() =>
      _auth.setLanguageCode(appStrings.localeName);

  @override
  Future<AccountUser> registerWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = result.user!;
      try {
        await user.updateDisplayName(displayName);
        await _useAppLanguage();
        await user.sendEmailVerification();
      } on FirebaseAuthException catch (error) {
        // La cuenta ya existe: el mensaje se puede pedir otra vez desde «Mi
        // cuenta».
        debugPrint('No se envió la confirmación: ${error.code}');
      }
      return _toAccountUser(_auth.currentUser ?? user)!;
    } on FirebaseAuthException catch (error) {
      throw _emailError(error);
    }
  }

  @override
  Future<AccountUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _toAccountUser(result.user)!;
    } on FirebaseAuthException catch (error) {
      throw _emailError(error);
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    try {
      await _useAppLanguage();
      await _auth.currentUser?.sendEmailVerification();
    } on FirebaseAuthException catch (error) {
      throw _emailError(error);
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _useAppLanguage();
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (error) {
      if (error.code == 'user-not-found') return;
      throw _emailError(error);
    }
  }

  @override
  Future<AccountUser?> reloadUser() async {
    try {
      await _auth.currentUser?.reload();
      final user = _auth.currentUser;
      // Las reglas de Firestore miran el token: hay que pedir uno nuevo, que
      // ya diga que el correo está confirmado.
      if (user != null && user.emailVerified) await user.getIdToken(true);
      return _toAccountUser(user);
    } on FirebaseAuthException catch (error) {
      throw _emailError(error);
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    try {
      await GoogleSignIn.instance.signOut();
    } on Object catch (error) {
      debugPrint('Google Sign-In no cerró sesión: $error');
    }
  }

  @override
  Future<void> deleteAccount({String? password}) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final account = _toAccountUser(user)!;
    // Primero la identidad: si no se confirma, no se borra nada. También evita
    // que alguien con el teléfono desbloqueado elimine la cuenta.
    if (account.usesPassword) {
      try {
        await user.reauthenticateWithCredential(
          EmailAuthProvider.credential(
            email: account.email,
            password: password ?? '',
          ),
        );
      } on FirebaseAuthException catch (error) {
        throw _emailError(error);
      }
    } else {
      final credential = await _googleCredential();
      if (credential == null) {
        throw const AccountException(AccountError.cancelled);
      }
      try {
        await user.reauthenticateWithCredential(credential);
      } on FirebaseAuthException catch (error) {
        throw error.code == 'user-mismatch'
            ? AccountException(AccountError.wrongCredentials, error.code)
            : _authError(error);
      }
    }
    try {
      // Los datos antes que la cuenta: las reglas exigen la sesión abierta.
      await _libraryDoc(user.uid).delete();
      await _profileDoc(user.uid).delete();
      await user.delete();
    } on FirebaseAuthException catch (error) {
      throw _authError(error);
    } on FirebaseException catch (error) {
      throw _firestoreError(error);
    }
    if (account.usesPassword) return;
    try {
      await GoogleSignIn.instance.disconnect();
    } on Object catch (error) {
      debugPrint('Google Sign-In no se desconectó: $error');
    }
  }

  AccountException _firestoreError(FirebaseException error) => AccountException(
    error.code == 'unavailable' ? AccountError.network : AccountError.unknown,
    error,
  );

  @override
  Future<UserProfile?> loadProfile(String uid) async {
    try {
      final snapshot = await _profileDoc(uid).get();
      final data = snapshot.data();
      return data == null ? null : UserProfile.fromJson(data);
    } on FirebaseException catch (error) {
      throw _firestoreError(error);
    }
  }

  @override
  Future<void> saveProfile(AccountUser user, UserProfile profile) async {
    try {
      await _profileDoc(user.uid).set({
        ...profile.toJson(),
        'email': user.email,
        'googlePhotoUrl': user.photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      throw _firestoreError(error);
    }
  }

  @override
  Future<CloudLibrary?> loadLibrary(String uid) async {
    try {
      final snapshot = await _libraryDoc(uid).get();
      return CloudLibrary.decode(snapshot.data()?['data'] as String?);
    } on FirebaseException catch (error) {
      throw _firestoreError(error);
    }
  }

  @override
  Future<void> saveLibrary(String uid, CloudLibrary library) async {
    try {
      await _libraryDoc(uid).set({
        // Se guarda como texto: así llega idéntico a los otros teléfonos y se
        // puede comparar para no subir lo mismo dos veces.
        'data': library.encode(),
        'schema': 1,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } on FirebaseException catch (error) {
      throw _firestoreError(error);
    }
  }

  @override
  Stream<CloudLibrary?> watchLibrary(String uid) => _libraryDoc(uid)
      .snapshots()
      .map(
        (snapshot) => CloudLibrary.decode(snapshot.data()?['data'] as String?),
      );
}
