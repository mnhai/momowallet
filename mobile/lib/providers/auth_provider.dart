import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../core/network/api_client.dart';
import '../core/storage/secure_storage_service.dart';
import '../models/user.dart';
import '../repositories/auth_repository.dart';
import '../repositories/user_repository.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, locked }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;
  final String? errorCode;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
    this.errorCode,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? errorMessage,
    String? errorCode,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      errorMessage: errorMessage,
      errorCode: errorCode,
    );
  }
}

final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  final userRepo = ref.watch(userRepositoryProvider);
  final storage = ref.watch(secureStorageProvider);
  return AuthNotifier(authRepo, userRepo, storage);
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;
  final UserRepository _userRepository;
  final SecureStorageService _storage;

  AuthNotifier(this._authRepository, this._userRepository, this._storage)
      : super(const AuthState()) {
    checkAuthStatus();
  }

  Future<void> checkAuthStatus() async {
    final token = await _storage.getAccessToken();
    if (token == null || token.isEmpty) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return;
    }

    try {
      final user = await _userRepository.getProfile();
      state = state.copyWith(status: AuthStatus.authenticated, user: user);
    } catch (_) {
      await _storage.clearAuthData();
      state = state.copyWith(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> login({
    required String phone,
    required String password,
    String? deviceId,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null, errorCode: null);
    try {
      final tokens = await _authRepository.login(
        phone: phone,
        password: password,
        deviceId: deviceId ?? 'mobile-app',
      );

      await _storage.saveTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      if (tokens.user?.id != null) {
        await _storage.saveUserId(tokens.user!.id);
      }

      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: tokens.user,
      );
      return true;
    } on AppException catch (e) {
      if (e.code == 'LOGIN_TEMP_LOCKED') {
        state = state.copyWith(
          status: AuthStatus.locked,
          errorMessage: e.message,
          errorCode: e.code,
        );
      } else {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          errorMessage: e.message,
          errorCode: e.code,
        );
      }
      return false;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Lỗi kết nối máy chủ, vui lòng thử lại',
      );
      return false;
    }
  }

  Future<Map<String, dynamic>?> registerStart({
    required String phone,
    required String fullName,
    required String password,
    String? email,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null, errorCode: null);
    try {
      final res = await _authRepository.registerStart(
        phone: phone,
        fullName: fullName,
        password: password,
        email: email,
      );
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return res;
    } on AppException catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: e.message,
        errorCode: e.code,
      );
      return null;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Không thể khởi tạo đăng ký, vui lòng thử lại',
      );
      return null;
    }
  }

  Future<bool> registerComplete({
    required String registrationId,
    required String authToken,
    String? deviceId,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null, errorCode: null);
    try {
      final tokens = await _authRepository.registerComplete(
        registrationId: registrationId,
        authToken: authToken,
        deviceId: deviceId ?? 'mobile-app',
      );

      await _storage.saveTokens(
        accessToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      if (tokens.user?.id != null) {
        await _storage.saveUserId(tokens.user!.id);
      }

      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: tokens.user,
      );
      return true;
    } on AppException catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: e.message,
        errorCode: e.code,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        errorMessage: 'Hoàn tất đăng ký không thành công',
      );
      return false;
    }
  }

  Future<void> logout() async {
    final refreshToken = await _storage.getRefreshToken();
    try {
      await _authRepository.logout(refreshToken);
    } catch (_) {}
    await _storage.clearAuthData();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}
