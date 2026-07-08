import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import '../../core/errors/exceptions.dart';
import '../../core/errors/failures.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/entities/user_entity.dart';
import '../services/remote/firebase_auth_service.dart';
import '../services/remote/firestore_service.dart';
import '../models/user_model.dart';

class AuthRepositoryImpl implements AuthRepository {
  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;

  AuthRepositoryImpl(this._authService, this._firestoreService);

  @override
  Stream<UserEntity?> get authStateChanges {
    return _authService.authStateChanges.map((fb.User? user) {
      if (user == null) return null;
      return UserEntity(
        uid: user.uid,
        name: user.displayName,
        email: user.email,
        photoURL: user.photoURL,
      );
    });
  }

  @override
  Future<UserEntity> signInWithGoogle() async {
    try {
      final credential = await _authService.signInWithGoogle();
      final fb.User user = credential.user!;
      final userModel = UserModel(
        uid: user.uid,
        name: user.displayName,
        email: user.email,
        photoURL: user.photoURL,
        provider: 'google',
        createdAt: DateTime.now(),
      );
      unawaited(_firestoreService.saveUser(userModel));
      return UserEntity(
        uid: user.uid,
        name: user.displayName,
        email: user.email,
        photoURL: user.photoURL,
      );
    } on AuthException catch (e) {
      throw AuthFailure(e.message, code: e.code);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    }
  }

  @override
  Future<UserEntity> signInWithFacebook() async {
    try {
      final credential = await _authService.signInWithFacebook();
      final fb.User user = credential.user!;
      final photoURL = user.photoURL ?? _authService.facebookPhotoUrl;
      final userModel = UserModel(
        uid: user.uid,
        name: user.displayName,
        email: user.email,
        photoURL: photoURL,
        provider: 'facebook',
        createdAt: DateTime.now(),
      );
      unawaited(_firestoreService.saveUser(userModel));
      return UserEntity(
        uid: user.uid,
        name: user.displayName,
        email: user.email,
        photoURL: photoURL,
      );
    } on AuthException catch (e) {
      throw AuthFailure(e.message, code: e.code);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    }
  }

  @override
  Future<UserEntity> signInWithEmail(String email, String password) async {
    try {
      final credential = await _authService.signInWithEmail(email, password);
      final fb.User user = credential.user!;
      return UserEntity(
        uid: user.uid,
        name: user.displayName,
        email: user.email,
        photoURL: user.photoURL,
      );
    } on AuthException catch (e) {
      throw AuthFailure(e.message, code: e.code);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    }
  }

  @override
  Future<UserEntity> signUpWithEmail(
      String name, String email, String password) async {
    try {
      final credential =
          await _authService.signUpWithEmail(email, password);
      await _authService.updateProfile(name);
      final fb.User user = credential.user!;
      final userModel = UserModel(
        uid: user.uid,
        name: name,
        email: user.email,
        provider: 'email',
        createdAt: DateTime.now(),
      );
      unawaited(_firestoreService.saveUser(userModel));
      await _authService.sendEmailVerification();
      return UserEntity(
        uid: user.uid,
        name: name,
        email: user.email,
        photoURL: user.photoURL,
      );
    } on AuthException catch (e) {
      throw AuthFailure(e.message, code: e.code);
    } on ServerException catch (e) {
      throw ServerFailure(e.message);
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _authService.sendPasswordResetEmail(email);
    } on AuthException catch (e) {
      throw AuthFailure(e.message, code: e.code);
    }
  }

  @override
  Future<void> signOut() async {
    await _authService.signOut();
  }

  @override
  Future<void> updateProfile(String name) async {
    try {
      await _authService.updateProfile(name);
    } on AuthException catch (e) {
      throw AuthFailure(e.message, code: e.code);
    }
  }
}
