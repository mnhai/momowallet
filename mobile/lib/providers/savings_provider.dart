import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/savings_product.dart';
import '../models/tailoc_account.dart';
import '../models/tailoc_interest_record.dart';
import '../models/term_deposit.dart';
import '../repositories/savings_repository.dart';
import 'wallet_provider.dart';

final savingsProductsProvider = FutureProvider.autoDispose<List<SavingsProductModel>>((ref) async {
  final repo = ref.watch(savingsRepositoryProvider);
  return repo.getProducts();
});

final termDepositsProvider = FutureProvider.autoDispose<List<TermDepositModel>>((ref) async {
  final repo = ref.watch(savingsRepositoryProvider);
  return repo.getDeposits();
});

final tailocOverviewProvider = FutureProvider.autoDispose<TailocAccountModel>((ref) async {
  final repo = ref.watch(savingsRepositoryProvider);
  return repo.getTailocOverview();
});

final tailocInterestHistoryProvider = FutureProvider.autoDispose<List<TailocInterestRecordModel>>((ref) async {
  final repo = ref.watch(savingsRepositoryProvider);
  return repo.getTailocInterestHistory();
});

class SavingsState {
  final bool isLoading;
  final String? errorMessage;

  SavingsState({
    this.isLoading = false,
    this.errorMessage,
  });

  SavingsState copyWith({
    bool? isLoading,
    String? errorMessage,
  }) {
    return SavingsState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

class SavingsNotifier extends StateNotifier<SavingsState> {
  final SavingsRepository _repo;
  final Ref _ref;

  SavingsNotifier(this._repo, this._ref) : super(SavingsState());

  Future<TermDepositPreviewModel> previewOpenDeposit({
    required String productCode,
    required int amount,
  }) async {
    return _repo.previewOpenDeposit(productCode: productCode, amount: amount);
  }

  Future<TermDepositModel> openDeposit({
    required String productCode,
    required int amount,
    String? authToken,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final result = await _repo.openDeposit(
        productCode: productCode,
        amount: amount,
        authToken: authToken,
      );
      _ref.invalidate(termDepositsProvider);
      _ref.invalidate(walletProvider);
      state = state.copyWith(isLoading: false);
      return result;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<TermDepositSettlePreviewModel> previewSettle(String id, {int? amount}) async {
    return _repo.previewSettle(id, amount: amount);
  }

  Future<TermDepositSettleModel> settleDeposit(String id, {int? amount, String? authToken}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final result = await _repo.settleDeposit(id, amount: amount, authToken: authToken);
      _ref.invalidate(termDepositsProvider);
      _ref.invalidate(walletProvider);
      state = state.copyWith(isLoading: false);
      return result;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<TailocAccountModel> depositTailoc({required int amount, String? authToken}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final result = await _repo.depositTailoc(amount: amount, authToken: authToken);
      _ref.invalidate(tailocOverviewProvider);
      _ref.invalidate(walletProvider);
      state = state.copyWith(isLoading: false);
      return result;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }

  Future<TailocAccountModel> withdrawTailoc({required int amount, String? authToken}) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final result = await _repo.withdrawTailoc(amount: amount, authToken: authToken);
      _ref.invalidate(tailocOverviewProvider);
      _ref.invalidate(walletProvider);
      state = state.copyWith(isLoading: false);
      return result;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      rethrow;
    }
  }
}

final savingsNotifierProvider = StateNotifierProvider<SavingsNotifier, SavingsState>((ref) {
  final repo = ref.watch(savingsRepositoryProvider);
  return SavingsNotifier(repo, ref);
});
