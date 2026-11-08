import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../models/user.dart';
import '../repositories/user_repository.dart';

class UserState {
  final UserModel? user;
  final bool isLoading;
  final String? errorMessage;

  const UserState({
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  UserState copyWith({
    UserModel? user,
    bool? isLoading,
    String? errorMessage,
  }) {
    return UserState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

final userProvider = StateNotifierProvider<UserNotifier, UserState>((ref) {
  final userRepo = ref.watch(userRepositoryProvider);
  return UserNotifier(userRepo);
});

class UserNotifier extends StateNotifier<UserState> {
  final UserRepository _userRepository;

  UserNotifier(this._userRepository) : super(const UserState());

  Future<void> fetchProfile() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final user = await _userRepository.getProfile();
      state = state.copyWith(user: user, isLoading: false);
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: 'Không thể tải thông tin hồ sơ');
    }
  }

  Future<bool> updateProfile({String? fullName, String? phone, String? email}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final user = await _userRepository.updateProfile(
        fullName: fullName,
        phone: phone,
        email: email,
      );
      state = state.copyWith(user: user, isLoading: false);
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: 'Cập nhật thông tin thất bại');
      return false;
    }
  }

  Future<bool> setPin(String pin) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await _userRepository.setPin(pin);
      if (state.user != null) {
        state = state.copyWith(
          user: state.user!.copyWith(hasPin: true),
          isLoading: false,
        );
      }
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: 'Không thể thiết lập mã PIN');
      return false;
    }
  }

  Future<bool> updateSettings({bool? biometricLoginEnabled, bool? pushEnabled}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final user = await _userRepository.updateSettings(
        biometricLoginEnabled: biometricLoginEnabled,
        pushEnabled: pushEnabled,
      );
      state = state.copyWith(user: user, isLoading: false);
      return true;
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: 'Không thể cập nhật cài đặt');
      return false;
    }
  }
}
