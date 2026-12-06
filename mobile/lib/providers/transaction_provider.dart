import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/bnpl/providers/bnpl_provider.dart';
import '../models/transaction.dart';
import '../repositories/transaction_repository.dart';
import 'wallet_provider.dart';

class TransactionListState {
  final List<TransactionModel> transactions;
  final bool isLoading;
  final String? errorMessage;

  const TransactionListState({
    this.transactions = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  TransactionListState copyWith({
    List<TransactionModel>? transactions,
    bool? isLoading,
    String? errorMessage,
  }) {
    return TransactionListState(
      transactions: transactions ?? this.transactions,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

final transactionsProvider = StateNotifierProvider<TransactionListNotifier, TransactionListState>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return TransactionListNotifier(repo, ref);
});

class TransactionListNotifier extends StateNotifier<TransactionListState> {
  final TransactionRepository _repository;
  final Ref _ref;
  Future<void>? _inFlightFetch;

  TransactionListNotifier(this._repository, this._ref) : super(const TransactionListState()) {
    fetchTransactions();
  }

  Future<void> fetchTransactions() {
    if (_inFlightFetch != null) return _inFlightFetch!;
    final future = _doFetchTransactions();
    _inFlightFetch = future;
    future.whenComplete(() {
      if (identical(_inFlightFetch, future)) {
        _inFlightFetch = null;
      }
    });
    return future;
  }

  Future<void> _doFetchTransactions() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _repository.getTransactions();
      state = state.copyWith(transactions: list, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  Future<TransactionModel> executeTransfer({
    required String recipientPhone,
    required int amount,
    String? note,
    required String authToken,
    String? idempotencyKey,
    String fundingSource = 'MAIN_WALLET',
  }) async {
    final result = await _repository.transfer(
      recipientPhone: recipientPhone,
      amount: amount,
      note: note,
      authToken: authToken,
      idempotencyKey: idempotencyKey,
      fundingSource: fundingSource,
    );
    _ref.read(walletProvider.notifier).fetchWallet();
    fetchTransactions();
    if (fundingSource == 'BNPL') {
      _ref.invalidate(bnplProfileProvider);
      _ref.invalidate(bnplDebtsProvider);
    }
    return result;
  }

  Future<TransactionModel> executeTopup({
    required String bankLinkId,
    required int amount,
    required String authToken,
    String? idempotencyKey,
  }) async {
    final result = await _repository.topup(
      bankLinkId: bankLinkId,
      amount: amount,
      authToken: authToken,
      idempotencyKey: idempotencyKey,
    );
    _ref.read(walletProvider.notifier).fetchWallet();
    fetchTransactions();
    return result;
  }

  Future<TransactionModel> executeWithdraw({
    required String bankLinkId,
    required int amount,
    required String authToken,
    String? idempotencyKey,
  }) async {
    final result = await _repository.withdraw(
      bankLinkId: bankLinkId,
      amount: amount,
      authToken: authToken,
      idempotencyKey: idempotencyKey,
    );
    _ref.read(walletProvider.notifier).fetchWallet();
    fetchTransactions();
    return result;
  }
}
