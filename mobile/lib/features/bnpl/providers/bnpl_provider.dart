import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/transaction_provider.dart';
import '../../../providers/wallet_provider.dart';
import '../models/bnpl_debt_model.dart';
import '../models/bnpl_profile_model.dart';
import '../models/bnpl_quote_model.dart';
import '../models/bnpl_repayment_model.dart';
import '../repositories/bnpl_repository.dart';

final bnplProfileProvider = FutureProvider.autoDispose<BnplProfileModel>((ref) async {
  final repo = ref.watch(bnplRepositoryProvider);
  return repo.getProfile();
});

final bnplDebtsProvider = FutureProvider.autoDispose<List<BnplDebtModel>>((ref) async {
  final repo = ref.watch(bnplRepositoryProvider);
  return repo.getDebts();
});

class BnplActionNotifier extends StateNotifier<AsyncValue<void>> {
  final BnplRepository _repo;
  final Ref _ref;

  BnplActionNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<BnplProfileModel?> register({String termsVersion = '1.0'}) async {
    state = const AsyncValue.loading();
    try {
      final res = await _repo.register(termsVersion: termsVersion);
      _ref.invalidate(bnplProfileProvider);
      state = const AsyncValue.data(null);
      return res;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  Future<BnplQuoteModel?> createQuote({
    required String method,
    int? amount,
  }) async {
    state = const AsyncValue.loading();
    try {
      final res = await _repo.createQuote(method: method, amount: amount);
      state = const AsyncValue.data(null);
      return res;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }

  Future<BnplRepaymentModel?> executeRepayment({
    required String quoteId,
    String? pin,
    String? authToken,
    String? idempotencyKey,
  }) async {
    state = const AsyncValue.loading();
    try {
      final res = await _repo.executeRepayment(
        quoteId: quoteId,
        pin: pin,
        authToken: authToken,
        idempotencyKey: idempotencyKey,
      );
      _ref.invalidate(bnplProfileProvider);
      _ref.invalidate(bnplDebtsProvider);
      _ref.read(walletProvider.notifier).fetchWallet();
      _ref.read(transactionsProvider.notifier).fetchTransactions();
      state = const AsyncValue.data(null);
      return res;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return null;
    }
  }
}

final bnplActionProvider = StateNotifierProvider<BnplActionNotifier, AsyncValue<void>>((ref) {
  final repo = ref.watch(bnplRepositoryProvider);
  return BnplActionNotifier(repo, ref);
});
