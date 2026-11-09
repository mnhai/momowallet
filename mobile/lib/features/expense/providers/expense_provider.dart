import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/expense_category.dart';
import '../models/expense_stats.dart';
import '../models/spending_limit.dart';
import '../repositories/expense_repository.dart';

final expenseCategoriesProvider = FutureProvider<List<ExpenseCategoryModel>>((ref) async {
  final repo = ref.watch(expenseRepositoryProvider);
  return repo.getCategories();
});

class StatsDateRange {
  final String? from;
  final String? to;

  const StatsDateRange({this.from, this.to});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatsDateRange &&
          runtimeType == other.runtimeType &&
          from == other.from &&
          to == other.to;

  @override
  int get hashCode => from.hashCode ^ to.hashCode;
}

final expenseStatsProvider = FutureProvider.family<ExpenseStatsModel, StatsDateRange>((ref, range) async {
  final repo = ref.watch(expenseRepositoryProvider);
  return repo.getStats(from: range.from, to: range.to);
});

class SpendingLimitsNotifier extends StateNotifier<AsyncValue<List<SpendingLimitModel>>> {
  final ExpenseRepository _repo;

  SpendingLimitsNotifier(this._repo) : super(const AsyncValue.loading()) {
    loadLimits();
  }

  Future<void> loadLimits() async {
    try {
      state = const AsyncValue.loading();
      final limits = await _repo.getLimits();
      state = AsyncValue.data(limits);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<SpendingLimitModel> createLimit({
    required int amount,
    required String periodType,
    String? startDate,
    String? endDate,
    bool? acknowledgeBelowSpent,
  }) async {
    final limit = await _repo.createLimit(
      amount: amount,
      periodType: periodType,
      startDate: startDate,
      endDate: endDate,
      acknowledgeBelowSpent: acknowledgeBelowSpent,
    );
    await loadLimits();
    return limit;
  }

  Future<SpendingLimitModel> updateLimit(
    String id, {
    required int amount,
    String? endDate,
    bool? acknowledgeBelowSpent,
  }) async {
    final limit = await _repo.updateLimit(
      id,
      amount: amount,
      endDate: endDate,
      acknowledgeBelowSpent: acknowledgeBelowSpent,
    );
    await loadLimits();
    return limit;
  }

  Future<void> deleteLimit(String id) async {
    await _repo.deleteLimit(id);
    await loadLimits();
  }
}

final spendingLimitsProvider =
    StateNotifierProvider<SpendingLimitsNotifier, AsyncValue<List<SpendingLimitModel>>>((ref) {
  final repo = ref.watch(expenseRepositoryProvider);
  return SpendingLimitsNotifier(repo);
});
