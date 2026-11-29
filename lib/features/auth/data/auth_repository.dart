import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/env.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/json_utils.dart';
import '../models/app_user.dart';

class AuthRepository {
  AuthRepository(this._api, this._auth);

  final ApiClient _api;
  final FirebaseAuth _auth;
  bool _googleInitialised = false;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentFirebaseUser => _auth.currentUser;

  Future<AppUser> sync({
    required String countryCode,
    String? name,
    String? phone,
    String language = 'en',
  }) async {
    final response = await _api.post(
      '/auth/sync',
      body: {
        'countryCode': countryCode,
        if (name != null && name.trim().isNotEmpty) 'name': name.trim(),
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        'language': language,
      },
    );
    final data = asMap(asMap(response)['data']);
    return AppUser.fromJson(data);
  }

  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
    required String countryCode,
    required String language,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return sync(
      countryCode: countryCode,
      name: credential.user?.displayName,
      language: language,
    );
  }

  Future<AppUser> registerWithEmail({
    required String name,
    required String email,
    required String password,
    required String countryCode,
    String? phone,
    required String language,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(name.trim());
    await credential.user?.reload();
    return sync(
      countryCode: countryCode,
      name: name,
      phone: phone,
      language: language,
    );
  }

  Future<AppUser> signInWithGoogle({
    required String countryCode,
    required String language,
  }) async {
    if (kIsWeb) {
      final credential = await _auth.signInWithPopup(GoogleAuthProvider());
      return sync(
        countryCode: countryCode,
        name: credential.user?.displayName,
        language: language,
      );
    }

    await _ensureGoogleInitialised();
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const ApiException(
        code: 'GOOGLE_ID_TOKEN_MISSING',
        message: 'Google did not return an ID token. Check the server client ID configuration.',
      );
    }
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final result = await _auth.signInWithCredential(credential);
    return sync(
      countryCode: countryCode,
      name: account.displayName ?? result.user?.displayName,
      language: language,
    );
  }

  Future<void> _ensureGoogleInitialised() async {
    if (_googleInitialised) return;
    _googleInitialised = true;
    await GoogleSignIn.instance.initialize(
      serverClientId: Env.googleServerClientId.isEmpty
          ? null
          : Env.googleServerClientId,
      clientId: Env.googleWebClientId.isEmpty ? null : Env.googleWebClientId,
    );
  }

  Future<void> sendPasswordReset(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<AppUser> updateProfile({
    String? name,
    String? phone,
    String? countryCode,
    String? language,
    String? nickname,
    String? username,
    bool? leaderboardOptIn,
  }) async {
    final response = await _api.patch(
      '/me',
      body: {
        if (name != null) 'name': name.trim(),
        if (phone != null) 'phone': phone.trim().isEmpty ? null : phone.trim(),
        'countryCode': ?countryCode,
        'language': ?language,
        if (nickname != null)
          'nickname': nickname.trim().isEmpty ? null : nickname.trim(),
        if (username != null) 'username': username.trim().toLowerCase(),
        'leaderboardOptIn': ?leaderboardOptIn,
      },
    );
    return AppUser.fromJson(asMap(asMap(response)['data']));
  }

  Future<void> deleteAccount() async {
    await _api.delete('/me');
    try {
      await _auth.currentUser?.delete();
    } on FirebaseAuthException catch (error) {
      if (error.code != 'requires-recent-login') rethrow;
    }
    await _auth.signOut();
    await _signOutGoogle();
  }

  Future<void> signOut() async {
    await _auth.signOut();
    await _signOutGoogle();
  }

  Future<void> _signOutGoogle() async {
    try {
      await GoogleSignIn.instance.signOut();
    } catch (_) {
      // Google sign-out is best effort; Firebase sign-out already happened.
    }
  }
}
