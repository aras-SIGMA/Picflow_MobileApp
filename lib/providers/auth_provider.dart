import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;

  const AuthState({required this.status, this.user, this.errorMessage});

  bool get isLoading => status == AuthStatus.loading;
  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;

  factory AuthState.initial() => const AuthState(status: AuthStatus.initial);

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authService = ref.watch(authServiceProvider);
  return AuthNotifier(authService);
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService;

  AuthNotifier(this._authService) : super(AuthState.initial()) {
    checkAuthStatus();
  }

  Future<void> checkAuthStatus() async {
    try {
      final hasToken = await _authService.hasStoredToken();
      if (!hasToken) {
        state = state.copyWith(status: AuthStatus.unauthenticated, user: null);
        return;
      }

      state = state.copyWith(status: AuthStatus.loading);
      final user = await _authService.getMe();
      state = state.copyWith(status: AuthStatus.authenticated, user: user);
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _authService.logout();
      }
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        user: null,
        errorMessage: null, // Silent on cold start so login screen opens clean
      );
    } catch (_) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        user: null,
        errorMessage: null, // Silent on cold start
      );
    }
  }

  Future<void> login({required String email, required String password}) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    try {
      final user = await _authService.login(email: email, password: password);
      state = state.copyWith(status: AuthStatus.authenticated, user: user);
    } on ApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString(),
      );
      rethrow;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'Gagal login. Periksa koneksi dan coba lagi.',
      );
      rethrow;
    }
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    try {
      final user = await _authService.register(
        username: username,
        email: email,
        password: password,
      );
      state = state.copyWith(status: AuthStatus.authenticated, user: user);
    } on ApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString(),
      );
      rethrow;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'Gagal registrasi. Periksa koneksi dan coba lagi.',
      );
      rethrow;
    }
  }

  Future<bool> updateProfile({
    String? fullName,
    String? bio,
    String? username,
  }) async {
    try {
      final user = await _authService.updateProfile(
        fullName: fullName,
        bio: bio,
        username: username,
      );
      state = state.copyWith(user: user, clearError: true);
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'Gagal menyimpan profil. Silakan coba lagi.',
      );
      return false;
    }
  }

  Future<bool> updateAvatar(XFile file) async {
    try {
      final url = await _authService.uploadProfilePicture(file);
      final user = state.user;
      if (user != null) {
        state = state.copyWith(
          user: user.copyWith(profilePictureUrl: url),
          clearError: true,
        );
      }
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    } catch (_) {
      state = state.copyWith(
        errorMessage: 'Gagal mengunggah foto profil. Silakan coba lagi.',
      );
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(status: AuthStatus.loading);
    await _authService.logout();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}
