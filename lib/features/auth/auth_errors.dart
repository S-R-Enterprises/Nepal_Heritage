import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/network/api_exception.dart';
import '../../../l10n/generated/app_localizations.dart';

String authErrorMessage(Object error, AppLocalizations l10n) {
  if (error is ApiException) {
    if (error.isNetwork) return l10n.networkError;
    return error.message;
  }

  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'invalid-credential':
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-email':
        return l10n.invalidCredentials;
      case 'email-already-in-use':
        return l10n.emailInUse;
      case 'weak-password':
        return l10n.weakPassword;
      case 'too-many-requests':
        return l10n.tooManyRequests;
      case 'operation-not-allowed':
      case 'admin-restricted-operation':
        return l10n.signInDisabled;
      case 'network-request-failed':
        return l10n.networkError;
      default:
        return error.message ?? l10n.authError;
    }
  }

  if (error is GoogleSignInException) {
    if (error.code == GoogleSignInExceptionCode.canceled) {
      return l10n.cancel;
    }
    return error.description ?? l10n.authError;
  }

  return l10n.authError;
}
