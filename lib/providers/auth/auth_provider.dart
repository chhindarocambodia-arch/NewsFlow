import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import '../../core/errors/failures.dart';
import '../../core/services/notification_service.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/services/remote/firebase_auth_service.dart';
import '../../data/services/remote/firebase_admin_service.dart';
import '../../data/services/remote/firestore_service.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';

final firebaseAuthServiceProvider = Provider<FirebaseAuthService>((ref) {
  return FirebaseAuthService();
});

final firebaseAdminServiceProvider = FutureProvider<FirebaseAdminService?>((ref) {
  return FirebaseAdminService.load();
});

final firestoreServiceProvider = Provider<FirestoreService>((ref) {
  return FirestoreService();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final authService = ref.watch(firebaseAuthServiceProvider);
  final firestoreService = ref.watch(firestoreServiceProvider);
  return AuthRepositoryImpl(authService, firestoreService);
});

enum AuthStatus { initial, loading, authenticated, unauthenticated, guest, error }

class AuthState {
  final AuthStatus status;
  final UserEntity? user;
  final Failure? failure;
  final String? message;
  final String? loadingProvider;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.failure,
    this.message,
    this.loadingProvider,
  });

  AuthState copyWith({
    AuthStatus? status,
    Object? user = _sentinel,
    Object? failure = _sentinel,
    Object? message = _sentinel,
    Object? loadingProvider = _sentinel,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: identical(user, _sentinel) ? this.user : user as UserEntity?,
      failure: identical(failure, _sentinel) ? this.failure : failure as Failure?,
      message: identical(message, _sentinel) ? this.message : message as String?,
      loadingProvider: identical(loadingProvider, _sentinel) ? this.loadingProvider : loadingProvider as String?,
    );
  }

  static const _sentinel = Object();
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;
  final FirebaseAuthService _authService;
  final FirestoreService _firestoreService;

  AuthNotifier(this._authRepository, this._authService, this._firestoreService)
      : super(const AuthState()) {
    _authService.authStateChanges.listen((fb.User? user) async {
      if (state.status == AuthStatus.initial || (user == null && state.status == AuthStatus.authenticated)) {
        if (user != null) {
          var photoURL = user.photoURL;
          var name = user.displayName;
          if (photoURL == null) {
            final userModel = await _firestoreService.getUser(user.uid);
            photoURL = userModel?.photoURL;
            name = userModel?.name ?? name;
          }
          state = AuthState(
            status: AuthStatus.authenticated,
            user: UserEntity(
              uid: user.uid,
              name: name,
              email: user.email,
              photoURL: photoURL,
            ),
          );
          await _syncFcmToken(user.uid);
        } else {
          state = const AuthState(status: AuthStatus.unauthenticated);
        }
      }
    });
  }

  Future<void> _syncFcmToken(String uid) async {
    final token = NotificationService.instance.fcmToken;
    if (token != null && token.isNotEmpty) {
      await _firestoreService.saveFcmToken(uid, token);
    }
  }

  Future<void> signInWithGoogle() async {
    state = state.copyWith(status: AuthStatus.loading, failure: null, loadingProvider: 'google');
    try {
      final user = await _authRepository.signInWithGoogle();
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        loadingProvider: null,
      );
      await _syncFcmToken(user.uid);
    } on AuthFailure catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        failure: e,
        message: e.message,
        loadingProvider: null,
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        message: e.toString(),
        loadingProvider: null,
      );
    }
  }

  Future<void> signInWithFacebook() async {
    state = state.copyWith(status: AuthStatus.loading, failure: null, loadingProvider: 'facebook');
    try {
      final user = await _authRepository.signInWithFacebook();
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        loadingProvider: null,
      );
      await _syncFcmToken(user.uid);
    } on AuthFailure catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        failure: e,
        message: e.message,
        loadingProvider: null,
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        message: e.toString(),
        loadingProvider: null,
      );
    }
  }

  Future<void> signInWithEmail(String email, String password) async {
    state = state.copyWith(status: AuthStatus.loading, failure: null, loadingProvider: 'email');
    try {
      final user = await _authRepository.signInWithEmail(email, password);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        loadingProvider: null,
      );
      await _syncFcmToken(user.uid);
    } on AuthFailure catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        failure: e,
        message: e.message,
        loadingProvider: null,
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        message: e.toString(),
        loadingProvider: null,
      );
    }
  }

  Future<void> signUpWithEmail(String name, String email, String password) async {
    state = state.copyWith(status: AuthStatus.loading, failure: null);
    try {
      final user = await _authRepository.signUpWithEmail(name, email, password);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        message: 'Verification email sent. Please verify your email.',
      );
      await _syncFcmToken(user.uid);
    } on AuthFailure catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        failure: e,
        message: e.message,
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        message: e.toString(),
      );
    }
  }

  Future<void> signInAsGuest() async {
    state = state.copyWith(
      status: AuthStatus.guest,
    );
  }

  Future<void> signOut() async {
    final uid = state.user?.uid;
    await _authRepository.signOut();
    state = const AuthState(status: AuthStatus.unauthenticated);
    if (uid != null) {
      await _firestoreService.removeFcmToken(uid);
    }
  }

  Future<String?> sendPasswordResetLink(String email) async {
    final previousStatus = state.status;
    state = state.copyWith(status: AuthStatus.loading, failure: null);
    try {
      final admin = await FirebaseAdminService.load();
      if (admin == null) {
        throw const AuthFailure(
            'Server config error. Try rebuilding the app.');
      }

      final link = await admin.generateResetLink(email);
      if (link == null) {
        throw const AuthFailure(
            'Too many requests. Please wait a minute and try again.');
      }

      state = state.copyWith(status: previousStatus, message: link);
      return link;
    } on AuthFailure catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        failure: e,
        message: e.message,
      );
      return null;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        message: e.toString(),
      );
      return null;
    }
  }

  Future<void> updateProfile(String name) async {
    try {
      await _authRepository.updateProfile(name);
      final currentUser = state.user;
      if (currentUser != null) {
        state = state.copyWith(
          user: UserEntity(
            uid: currentUser.uid,
            name: name,
            email: currentUser.email,
            photoURL: currentUser.photoURL,
          ),
        );
      }
    } on AuthFailure catch (e) {
      state = state.copyWith(failure: e, message: e.message);
    }
  }

  void clearError() {
    state = state.copyWith(failure: null, message: null);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authRepository = ref.watch(authRepositoryProvider);
  final authService = ref.watch(firebaseAuthServiceProvider);
  final firestoreService = ref.watch(firestoreServiceProvider);
  return AuthNotifier(authRepository, authService, firestoreService);
});
