import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../models/group_activity_model.dart';
import '../models/group_fund_model.dart';
import '../models/group_invitation_model.dart';

final groupFundRepositoryProvider = Provider<GroupFundRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return GroupFundRepository(dio);
});

class GroupFundRepository {
  final Dio _dio;

  GroupFundRepository(this._dio);

  Future<List<GroupFundModel>> getMyFunds() async {
    final response = await _dio.get(ApiEndpoints.groupFunds);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => GroupFundModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<GroupFundModel> getFundDetail(String id) async {
    final response = await _dio.get(ApiEndpoints.groupFundDetail(id));
    return GroupFundModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<GroupFundModel> createFund({
    required String name,
    String? description,
    String? goalDescription,
    int? targetAmount,
    String? contributionRuleText,
    int? minContribution,
    int? maxWithdrawPerTxn,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.groupFunds,
      data: {
        'name': name,
        'description': description,
        'goalDescription': goalDescription,
        'targetAmount': targetAmount,
        'contributionRuleText': contributionRuleText,
        'minContribution': minContribution,
        'maxWithdrawPerTxn': maxWithdrawPerTxn,
      },
    );
    return GroupFundModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<GroupFundModel> updateFund(
    String id, {
    String? name,
    String? description,
    String? goalDescription,
    int? targetAmount,
    String? contributionRuleText,
    int? minContribution,
    int? maxWithdrawPerTxn,
  }) async {
    final response = await _dio.put(
      ApiEndpoints.groupFundDetail(id),
      data: {
        if (name != null) 'name': name,
        if (description != null) 'description': description,
        if (goalDescription != null) 'goalDescription': goalDescription,
        if (targetAmount != null) 'targetAmount': targetAmount,
        if (contributionRuleText != null) 'contributionRuleText': contributionRuleText,
        if (minContribution != null) 'minContribution': minContribution,
        if (maxWithdrawPerTxn != null) 'maxWithdrawPerTxn': maxWithdrawPerTxn,
      },
    );
    return GroupFundModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<GroupInvitationModel> inviteMember(String fundId, String phone) async {
    final response = await _dio.post(
      ApiEndpoints.groupFundInvite(fundId),
      data: {'phone': phone},
    );
    return GroupInvitationModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<List<GroupInvitationModel>> getPendingInvitations() async {
    final response = await _dio.get(ApiEndpoints.groupFundInvitations);
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => GroupInvitationModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<GroupFundModel> respondInvitation(String invitationId, bool accept) async {
    final response = await _dio.post(
      ApiEndpoints.groupFundRespondInvitation(invitationId),
      data: {'accept': accept},
    );
    return GroupFundModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<GroupFundModel> contribute(
    String fundId,
    int amount, {
    String? note,
    String? idempotencyKey,
  }) async {
    final options = Options(
      headers: {
        if (idempotencyKey != null) 'Idempotency-Key': idempotencyKey,
      },
    );
    final response = await _dio.post(
      ApiEndpoints.groupFundContribute(fundId),
      data: {
        'amount': amount,
        if (note != null) 'note': note,
      },
      options: options,
    );
    return GroupFundModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<GroupFundModel> withdraw(
    String fundId,
    int amount, {
    String? note,
    String? idempotencyKey,
  }) async {
    final options = Options(
      headers: {
        if (idempotencyKey != null) 'Idempotency-Key': idempotencyKey,
      },
    );
    final response = await _dio.post(
      ApiEndpoints.groupFundWithdraw(fundId),
      data: {
        'amount': amount,
        if (note != null) 'note': note,
      },
      options: options,
    );
    return GroupFundModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<void> leaveFund(String fundId) async {
    await _dio.post(ApiEndpoints.groupFundLeave(fundId));
  }

  Future<void> removeMember(String fundId, String memberUserId) async {
    await _dio.delete(ApiEndpoints.groupFundRemoveMember(fundId, memberUserId));
  }

  Future<GroupFundModel> dissolveFund(String fundId) async {
    final response = await _dio.post(ApiEndpoints.groupFundDissolve(fundId));
    return GroupFundModel.fromJson(response.data['data'] as Map<String, dynamic>);
  }

  Future<List<GroupActivityModel>> getActivities(String fundId) async {
    final response = await _dio.get(ApiEndpoints.groupFundActivities(fundId));
    final list = response.data['data'] as List<dynamic>? ?? [];
    return list.map((e) => GroupActivityModel.fromJson(e as Map<String, dynamic>)).toList();
  }
}
