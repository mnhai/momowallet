import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../models/wallet.dart';
import '../repositories/wallet_repository.dart';

class WalletState {
  final WalletModel? wallet;
  final bool isLoading;
  final String? errorMessage;

  const WalletState({
    this.wallet,
    this.isLoading = false,
    this.errorMessage,
  });

  WalletState copyWith({
    WalletModel? wallet,
    bool? isLoading,
    String? errorMessage,
  }) {
    return WalletState(
      wallet: wallet ?? this.wallet,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

/// Quản lý trạng thái hiển thị số dư (mắt ẩn/hiện)
final isBalanceVisibleProvider = StateProvider<bool>((ref) => true);

/// Quản lý dữ liệu ví người dùng
final walletProvider = StateNotifierProvider<WalletNotifier, WalletState>((ref) {
  final walletRepo = ref.watch(walletRepositoryProvider);
  return WalletNotifier(walletRepo);
});

class WalletNotifier extends StateNotifier<WalletState> {
  final WalletRepository _walletRepository;
  Future<void>? _inFlightFetch;

  WalletNotifier(this._walletRepository) : super(const WalletState()) {
    fetchWallet();
  }

  Future<void> fetchWallet() {
    if (_inFlightFetch != null) return _inFlightFetch!;
    final future = _doFetchWallet();
    _inFlightFetch = future;
    future.whenComplete(() {
      if (identical(_inFlightFetch, future)) {
        _inFlightFetch = null;
      }
    });
    return future;
  }

  Future<void> _doFetchWallet() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final wallet = await _walletRepository.getWallet();
      state = state.copyWith(wallet: wallet, isLoading: false);
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Không thể tải thông tin ví tiền',
      );
    }
  }
}
