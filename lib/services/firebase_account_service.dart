import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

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

  static bool get isConfigured => [
    apiKey,
    appId,
    senderId,
    projectId,
    webClientId,
  ].every((value) => value.isNotEmpty);
}

/// Cuenta de Google con Firebase Authentication y datos en Cloud Firestore:
///
/// - `users/{uid}`: perfil (nombre, apellido, correo y foto).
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
  Future<void> deleteAccount() async {
    final user = _auth.currentUser;
    if (user == null) return;
    try {
      // Primero los datos (las reglas exigen la sesión abierta) y luego la
      // cuenta.
      await _libraryDoc(user.uid).delete();
      await _profileDoc(user.uid).delete();
      try {
        await user.delete();
      } on FirebaseAuthException catch (error) {
        if (error.code != 'requires-recent-login') rethrow;
        // Google pide confirmar la cuenta si la sesión es antigua.
        final credential = await _googleCredential();
        if (credential == null) {
          throw AccountException(AccountError.unknown, error);
        }
        await user.reauthenticateWithCredential(credential);
        await user.delete();
      }
    } on FirebaseAuthException catch (error) {
      throw _authError(error);
    } on FirebaseException catch (error) {
      throw _firestoreError(error);
    }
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
