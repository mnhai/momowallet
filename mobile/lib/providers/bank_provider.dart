import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/errors/app_exception.dart';
import '../models/bank.dart';
import '../models/bank_link.dart';
import '../repositories/bank_repository.dart';

class BankLinksState {
  final List<BankLinkModel> links;
  final bool isLoading;
  final String? errorMessage;

  const BankLinksState({
    this.links = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  BankLinksState copyWith({
    List<BankLinkModel>? links,
    bool? isLoading,
    String? errorMessage,
  }) {
    return BankLinksState(
      links: links ?? this.links,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

final supportedBanksProvider = FutureProvider<List<BankModel>>((ref) async {
  final bankRepo = ref.watch(bankRepositoryProvider);
  return await bankRepo.getSupportedBanks();
});

final bankLinksProvider = StateNotifierProvider<BankLinksNotifier, BankLinksState>((ref) {
  final bankRepo = ref.watch(bankRepositoryProvider);
  return BankLinksNotifier(bankRepo);
});

class BankLinksNotifier extends StateNotifier<BankLinksState> {
  final BankRepository _bankRepository;
  Future<void>? _inFlightFetch;

  BankLinksNotifier(this._bankRepository) : super(const BankLinksState()) {
    fetchBankLinks();
  }

  Future<void> fetchBankLinks() {
    if (_inFlightFetch != null) return _inFlightFetch!;
    final future = _doFetchBankLinks();
    _inFlightFetch = future;
    future.whenComplete(() {
      if (identical(_inFlightFetch, future)) {
        _inFlightFetch = null;
      }
    });
    return future;
  }

  Future<void> _doFetchBankLinks() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final links = await _bankRepository.getBankLinks();
      state = state.copyWith(links: links, isLoading: false);
    } on AppException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Không thể tải danh sách tài khoản liên kết',
      );
    }
  }

  Future<BankLinkModel> linkBank({
    required String verificationId,
    required String authToken,
  }) async {
    final newLink = await _bankRepository.linkBank(
      verificationId: verificationId,
      authToken: authToken,
    );
    await fetchBankLinks();
    return newLink;
  }

  Future<BankLinkModel> unlinkBank({
    required String bankLinkId,
    required String authToken,
  }) async {
    final unlinked = await _bankRepository.unlinkBank(
      bankLinkId: bankLinkId,
      authToken: authToken,
    );
    await fetchBankLinks();
    return unlinked;
  }
}
