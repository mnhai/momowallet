import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/ekyc_profile.dart';
import '../models/ekyc_session.dart';
import '../repositories/ekyc_repository.dart';
import 'auth_provider.dart';

class EkycState {
  final bool isLoading;
  final EkycSessionModel? currentSession;
  final String? frontImagePath;
  final String? backImagePath;
  final String? selfieImagePath;
  final List<String> missingSlots;
  final bool readyToSubmit;
  final EkycProfileModel? verifiedProfile;
  final String? errorMessage;

  EkycState({
    this.isLoading = false,
    this.currentSession,
    this.frontImagePath,
    this.backImagePath,
    this.selfieImagePath,
    this.missingSlots = const ['FRONT', 'BACK', 'SELFIE'],
    this.readyToSubmit = false,
    this.verifiedProfile,
    this.errorMessage,
  });

  EkycState copyWith({
    bool? isLoading,
    EkycSessionModel? currentSession,
    String? frontImagePath,
    String? backImagePath,
    String? selfieImagePath,
    List<String>? missingSlots,
    bool? readyToSubmit,
    EkycProfileModel? verifiedProfile,
    bool clearVerifiedProfile = false,
    String? errorMessage,
  }) {
    return EkycState(
      isLoading: isLoading ?? this.isLoading,
      currentSession: currentSession ?? this.currentSession,
      frontImagePath: frontImagePath ?? this.frontImagePath,
      backImagePath: backImagePath ?? this.backImagePath,
      selfieImagePath: selfieImagePath ?? this.selfieImagePath,
      missingSlots: missingSlots ?? this.missingSlots,
      readyToSubmit: readyToSubmit ?? this.readyToSubmit,
      verifiedProfile: clearVerifiedProfile ? null : (verifiedProfile ?? this.verifiedProfile),
      errorMessage: errorMessage,
    );
  }
}

final ekycProvider = StateNotifierProvider<EkycNotifier, EkycState>((ref) {
  final repository = ref.watch(ekycRepositoryProvider);
  return EkycNotifier(repository, ref);
});

class EkycNotifier extends StateNotifier<EkycState> {
  final EkycRepository _repository;
  final Ref _ref;

  EkycNotifier(this._repository, this._ref) : super(EkycState());

  Future<void> startSession() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final session = await _repository.createSession();
      state = state.copyWith(
        isLoading: false,
        currentSession: session,
        missingSlots: ['FRONT', 'BACK', 'SELFIE'],
        readyToSubmit: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<void> uploadSlot({
    required String slot,
    String? filePath,
    String? simulatedPath,
  }) async {
    if (state.currentSession == null) {
      await startSession();
    }
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final res = await _repository.uploadImage(
        ekycId: state.currentSession!.ekycId,
        slot: slot,
        filePath: filePath,
        simulatedPath: simulatedPath,
      );

      String? front = state.frontImagePath;
      String? back = state.backImagePath;
      String? selfie = state.selfieImagePath;

      if (slot == 'FRONT') front = filePath ?? simulatedPath ?? res.imageUrl;
      if (slot == 'BACK') back = filePath ?? simulatedPath ?? res.imageUrl;
      if (slot == 'SELFIE') selfie = filePath ?? simulatedPath ?? res.imageUrl;

      state = state.copyWith(
        isLoading: false,
        frontImagePath: front,
        backImagePath: back,
        selfieImagePath: selfie,
        missingSlots: res.missingSlots,
        readyToSubmit: res.readyToSubmit,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<EkycProfileModel> submit() async {
    if (state.currentSession == null) {
      throw Exception('Chưa có phiên định danh eKYC');
    }
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final profile = await _repository.submitVerification(state.currentSession!.ekycId);
      state = state.copyWith(
        isLoading: false,
        verifiedProfile: profile,
      );
      if (profile.isVerified) {
        await _ref.read(authStateProvider.notifier).refreshProfile();
      }
      return profile;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  /// Hoàn tất định danh eKYC mẫu cho môi trường thử nghiệm (bỏ qua chụp ảnh thật).
  Future<EkycProfileModel> completeDemoEkyc() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      if (state.currentSession == null) {
        final session = await _repository.createSession();
        state = state.copyWith(
          currentSession: session,
          missingSlots: ['FRONT', 'BACK', 'SELFIE'],
          readyToSubmit: false,
        );
      }

      final ekycId = state.currentSession!.ekycId;
      const demoFront = '/uploads/demo_cccd_front.jpg';
      const demoBack = '/uploads/demo_cccd_back.jpg';
      const demoSelfie = '/uploads/demo_selfie.jpg';

      await _repository.uploadImage(
        ekycId: ekycId,
        slot: 'FRONT',
        simulatedPath: demoFront,
      );
      await _repository.uploadImage(
        ekycId: ekycId,
        slot: 'BACK',
        simulatedPath: demoBack,
      );
      final lastRes = await _repository.uploadImage(
        ekycId: ekycId,
        slot: 'SELFIE',
        simulatedPath: demoSelfie,
      );

      state = state.copyWith(
        frontImagePath: demoFront,
        backImagePath: demoBack,
        selfieImagePath: demoSelfie,
        missingSlots: lastRes.missingSlots,
        readyToSubmit: lastRes.readyToSubmit,
      );

      final profile = await _repository.submitVerification(ekycId);
      state = state.copyWith(
        isLoading: false,
        verifiedProfile: profile,
      );
      if (profile.isVerified) {
        await _ref.read(authStateProvider.notifier).refreshProfile();
      }
      return profile;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<void> loadMyEkyc() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final profile = await _repository.getMyEkyc();
      state = state.copyWith(isLoading: false, verifiedProfile: profile);
    } catch (_) {
      // Tài khoản chưa có hồ sơ eKYC (404) hoặc chưa định danh: xóa profile cũ để tránh hiển thị nhầm
      state = state.copyWith(
        isLoading: false,
        clearVerifiedProfile: true,
        errorMessage: null,
      );
    }
  }

  void reset() {
    state = EkycState();
  }
}
