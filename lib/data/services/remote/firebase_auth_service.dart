import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../core/errors/exceptions.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    clientId: kIsWeb
        ? '750742890448-ie1j8kuheb7jlm9456g2dembo6iroa9b.apps.googleusercontent.com'
        : null,
  );
  final FacebookAuth _facebookAuth = FacebookAuth.instance;

  String? _facebookPhotoUrl;
  String? get facebookPhotoUrl => _facebookPhotoUrl;

  Stream<User?> get authStateChanges => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw AuthException(message: 'Sign in cancelled');
      }
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      return await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      throw AuthException(
        message: _getFirebaseErrorMessage(e.code),
        code: e.code,
      );
    }
  }

  Future<UserCredential> signInWithEmail(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(
        message: _getFirebaseErrorMessage(e.code),
        code: e.code,
      );
    }
  }

  Future<UserCredential> signUpWithEmail(
      String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(
        message: _getFirebaseErrorMessage(e.code),
        code: e.code,
      );
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      throw AuthException(
        message: _getFirebaseErrorMessage(e.code),
        code: e.code,
      );
    }
  }

  Future<void> sendEmailVerification() async {
    try {
      await _auth.currentUser?.sendEmailVerification();
    } on FirebaseAuthException catch (e) {
      throw AuthException(
        message: _getFirebaseErrorMessage(e.code),
        code: e.code,
      );
    }
  }

  Future<void> updateProfile(String displayName) async {
    try {
      await _auth.currentUser?.updateDisplayName(displayName);
      await _auth.currentUser?.reload();
    } on FirebaseAuthException catch (e) {
      throw AuthException(
        message: _getFirebaseErrorMessage(e.code),
        code: e.code,
      );
    }
  }

  Future<UserCredential> signInWithFacebook() async {
    try {
      final LoginResult result = await _facebookAuth.login(
        permissions: ['email', 'public_profile'],
      );
      if (result.status == LoginStatus.cancelled) {
        throw AuthException(message: 'Facebook sign in cancelled');
      }
      if (result.status != LoginStatus.success) {
        final msg = result.message ?? 'Facebook sign in failed';
        throw AuthException(message: msg);
      }
      if (result.accessToken == null) {
        throw AuthException(message: 'No access token returned');
      }
      final OAuthCredential credential =
          FacebookAuthProvider.credential(result.accessToken!.tokenString);
      final userCredential = await _auth.signInWithCredential(credential);
      try {
        final userData = await _facebookAuth.getUserData(
          fields: 'picture.width(300).height(300)',
        );
        _facebookPhotoUrl = userData['picture']?['data']?['url'] as String?;
      } catch (_) {
        _facebookPhotoUrl = null;
      }
      return userCredential;
    } on FirebaseAuthException catch (e) {
      throw AuthException(
        message: _getFirebaseErrorMessage(e.code),
        code: e.code,
      );
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException(message: 'Facebook login error: ${e.toString()}');
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _facebookAuth.logOut();
    await _auth.signOut();
  }

  String _getFirebaseErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No user found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'invalid-email':
        return 'Invalid email address';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'email-already-in-use':
        return 'An account with this email already exists';
      case 'operation-not-allowed':
        return 'This sign-in method is not allowed';
      case 'weak-password':
        return 'Password is too weak';
      case 'account-exists-with-different-credential':
        return 'An account already exists with a different sign-in method';
      case 'invalid-credential':
        return 'Invalid credentials';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later';
      default:
        return 'An authentication error occurred';
    }
  }
}
