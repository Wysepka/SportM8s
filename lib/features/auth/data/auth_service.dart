import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:sportm8s/core/logging/logger_service.dart';

/// [AuthResult.errorCode] values that don't come from Firebase or Google.
abstract final class AuthErrorCodes {
  static const String cancelled = 'cancelled';
  static const String unknown = 'unknown';
}

/// Outcome of a sign-in / sign-up. Failures carry a code (Firebase, Google or
/// [AuthErrorCodes]); the UI turns it into text with `authErrorMessage`.
class AuthResult {
  final User? user;
  final String? errorCode;

  /// False when the account was created but the verification email could not
  /// be sent. The user can request it again on the verification screen.
  final bool verificationEmailSent;

  const AuthResult.success(User this.user, {this.verificationEmailSent = true}) : errorCode = null;

  const AuthResult.failure(String this.errorCode)
      : user = null,
        verificationEmailSent = false;

  bool get isCancelled => errorCode == AuthErrorCodes.cancelled;
}

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final LoggerService loggerService = LoggerService();

  // Sign in with email and password
  Future<AuthResult> signInWithEmailPassword(String email, String password) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return _resultFrom(userCredential, 'email sign-in');
    } on FirebaseAuthException catch (e) {
      loggerService.error('Firebase Auth Exception during email sign-in Error:${e.toString()}');
      return AuthResult.failure(e.code);
    } catch (e) {
      loggerService.error('Unexpected error during email sign-in Error:${e.toString()}');
      return const AuthResult.failure(AuthErrorCodes.unknown);
    }
  }

  // Sign up with email and password
  Future<AuthResult> signUpWithEmailPassword(String email, String password) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = userCredential.user;
      if (user == null) {
        return _resultFrom(userCredential, 'sign-up');
      }

      // The account exists from here on, so a failed email must not be
      // reported as a failed sign-up.
      final emailError = await sendVerificationEmail();
      loggerService.info('New user created successfully with email');
      return AuthResult.success(user, verificationEmailSent: emailError == null);
    } on FirebaseAuthException catch (e) {
      loggerService.error('Firebase Auth Exception during sign-up Error:${e.toString()}');
      return AuthResult.failure(e.code);
    } catch (e) {
      loggerService.error('Unexpected error during sign-up Error:${e.toString()}');
      return const AuthResult.failure(AuthErrorCodes.unknown);
    }
  }

  // Sign in with Google
  Future<AuthResult> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser == null) {
        loggerService.warning('Google sign-in was cancelled by user');
        return const AuthResult.failure(AuthErrorCodes.cancelled);
      }

      loggerService.info('Google sign-in successful, getting auth details');
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      return _resultFrom(userCredential, 'Google sign-in');

    } on FirebaseAuthException catch (e) {
      loggerService.error('Firebase Auth Exception during Google sign-in Error:${e.toString()}');
      return AuthResult.failure(e.code);
    } on PlatformException catch (e) {
      loggerService.error('Platform Exception during Google sign-in Error:${e.toString()}');
      final cancelled = e.code == 'sign_in_canceled' || e.code == 'canceled';
      return AuthResult.failure(cancelled ? AuthErrorCodes.cancelled : e.code);
    } catch (e) {
      loggerService.error('Unexpected error during Google sign-in Error:${e.toString()}');
      return const AuthResult.failure(AuthErrorCodes.unknown);
    }
  }

  AuthResult _resultFrom(UserCredential credential, String action) {
    final user = credential.user;
    if (user == null) {
      loggerService.error('No user returned after $action');
      return const AuthResult.failure(AuthErrorCodes.unknown);
    }
    loggerService.info('Successful $action');
    return AuthResult.success(user);
  }

  /// Signs out of Firebase and Google.
  ///
  /// Only the Firebase sign-out has to succeed (it is what ends the session).
  /// The Google part is best effort: `signOut()` clears the cached account, so
  /// the next Google sign-in shows the account picker (switching accounts).
  /// `disconnect()` is not used: it revokes the app's access, which is more
  /// than switching an account needs, and it fails on some devices.
  Future<void> signOut() async {
    try {
      try {
        if (await _googleSignIn.isSignedIn()) {
          await _googleSignIn.signOut();
        }
      } catch (e) {
        loggerService.warning('Google sign-out failed, continuing with Firebase sign-out. Error:${e.toString()}');
      }

      await _auth.signOut();

      if(kIsWeb) {
        // Clear any web storage/cache if running on web
        await _auth.setPersistence(Persistence.NONE);
      }

      loggerService.info('User signed out successfully');
    } catch (e) {
      loggerService.error('Error during sign-out Error:${e.toString()}');
      throw Exception('Failed to sign out: $e');
    }
  }

  Future<bool> hasUserVerifiedEmail() async{
    try{
      final user = _auth.currentUser;
      if (user == null) return false;

      await user.reload();                // fetch latest user profile from Firebase
      final refreshedUser = _auth.currentUser; // get updated instance

      return refreshedUser?.emailVerified ?? false;
    }
    catch(e){
      loggerService.error('Error during email-verification Error:${e.toString()}');
      throw Exception('Failed to check email verification: $e');
    }
  }

  /// Sends the verification email to the signed-in user. Returns `null` on
  /// success, otherwise an error code.
  Future<String?> sendVerificationEmail() => _runForErrorCode('verification email', () async {
        final user = _auth.currentUser;
        if (user == null) throw StateError('No signed-in user');

        await user.sendEmailVerification(ActionCodeSettings(
          url: 'https://auth.sportm8s.app/auth/verified', // where user ends up after success
          handleCodeInApp: false,                   // web first
        ));
      });

  /// Returns `null` on success, otherwise an error code.
  Future<String?> sendPasswordResetEmail(String email) =>
      _runForErrorCode('password reset', () => _auth.sendPasswordResetEmail(email: email));

  Future<String?> _runForErrorCode(String action, Future<void> Function() run) async {
    try {
      await run();
      loggerService.info('Sent: $action');
      return null;
    } on FirebaseAuthException catch (e) {
      loggerService.error('Firebase Auth Exception during $action Error:${e.toString()}');
      return e.code;
    } catch (e) {
      loggerService.error('Unexpected error during $action Error:${e.toString()}');
      return AuthErrorCodes.unknown;
    }
  }

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();
}

// Providers
final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});
