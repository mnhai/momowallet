import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/group_activity_model.dart';
import '../models/group_fund_model.dart';
import '../models/group_invitation_model.dart';
import '../repositories/group_fund_repository.dart';

final myGroupFundsProvider = FutureProvider.autoDispose<List<GroupFundModel>>((ref) async {
  final repo = ref.watch(groupFundRepositoryProvider);
  return repo.getMyFunds();
});

final groupFundDetailProvider = FutureProvider.autoDispose.family<GroupFundModel, String>((ref, fundId) async {
  final repo = ref.watch(groupFundRepositoryProvider);
  return repo.getFundDetail(fundId);
});

final groupFundActivitiesProvider = FutureProvider.autoDispose.family<List<GroupActivityModel>, String>((ref, fundId) async {
  final repo = ref.watch(groupFundRepositoryProvider);
  return repo.getActivities(fundId);
});

final pendingInvitationsProvider = FutureProvider.autoDispose<List<GroupInvitationModel>>((ref) async {
  final repo = ref.watch(groupFundRepositoryProvider);
  return repo.getPendingInvitations();
});

class GroupFundActionNotifier extends StateNotifier<AsyncValue<void>> {
  final GroupFundRepository _repo;
  final Ref _ref;

  GroupFundActionNotifier(this._repo, this._ref) : super(const AsyncValue.data(null));

  Future<GroupFundModel?> createFund({
    required String name,
    String? description,
    String? goalDescription,
    int? targetAmount,
    String? contributionRuleText,
    int? minContribution,
    int? maxWithdrawPerTxn,
  }) async {
    state = const AsyncValue.loading();
    try {
      final res = await _repo.createFund(
        name: name,
        description: description,
        goalDescription: goalDescription,
        targetAmount: targetAmount,
        contributionRuleText: contributionRuleText,
        minContribution: minContribution,
        maxWithdrawPerTxn: maxWithdrawPerTxn,
      );
      _ref.invalidate(myGroupFundsProvider);
      state = const AsyncValue.data(null);
      return res;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> contribute(String fundId, int amount, {String? note}) async {
    state = const AsyncValue.loading();
    try {
      await _repo.contribute(fundId, amount, note: note);
      _ref.invalidate(myGroupFundsProvider);
      _ref.invalidate(groupFundDetailProvider(fundId));
      _ref.invalidate(groupFundActivitiesProvider(fundId));
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> withdraw(String fundId, int amount, {String? note}) async {
    state = const AsyncValue.loading();
    try {
      await _repo.withdraw(fundId, amount, note: note);
      _ref.invalidate(myGroupFundsProvider);
      _ref.invalidate(groupFundDetailProvider(fundId));
      _ref.invalidate(groupFundActivitiesProvider(fundId));
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> inviteMember(String fundId, String phone) async {
    state = const AsyncValue.loading();
    try {
      await _repo.inviteMember(fundId, phone);
      _ref.invalidate(groupFundDetailProvider(fundId));
      _ref.invalidate(groupFundActivitiesProvider(fundId));
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> respondInvitation(String invitationId, bool accept, {String? fundId}) async {
    state = const AsyncValue.loading();
    try {
      await _repo.respondInvitation(invitationId, accept);
      _ref.invalidate(pendingInvitationsProvider);
      _ref.invalidate(myGroupFundsProvider);
      if (fundId != null) {
        _ref.invalidate(groupFundDetailProvider(fundId));
      }
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> leaveFund(String fundId) async {
    state = const AsyncValue.loading();
    try {
      await _repo.leaveFund(fundId);
      _ref.invalidate(myGroupFundsProvider);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> removeMember(String fundId, String memberUserId) async {
    state = const AsyncValue.loading();
    try {
      await _repo.removeMember(fundId, memberUserId);
      _ref.invalidate(groupFundDetailProvider(fundId));
      _ref.invalidate(groupFundActivitiesProvider(fundId));
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  Future<void> dissolveFund(String fundId) async {
    state = const AsyncValue.loading();
    try {
      await _repo.dissolveFund(fundId);
      _ref.invalidate(myGroupFundsProvider);
      _ref.invalidate(groupFundDetailProvider(fundId));
      _ref.invalidate(groupFundActivitiesProvider(fundId));
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}

final groupFundActionNotifierProvider = StateNotifierProvider<GroupFundActionNotifier, AsyncValue<void>>((ref) {
  final repo = ref.watch(groupFundRepositoryProvider);
  return GroupFundActionNotifier(repo, ref);
});
