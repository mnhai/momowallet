import 'group_member_model.dart';

class GroupFundModel {
  final String id;
  final String groupCode;
  final String name;
  final String? description;
  final String? goalDescription;
  final int? targetAmount;
  final String? contributionRuleText;
  final int? minContribution;
  final int? maxWithdrawPerTxn;
  final String leaderUserId;
  final String leaderName;
  final String leaderPhone;
  final String accountId;
  final int balance;
  final String status;
  final int memberCount;
  final String? currentUserRole;
  final bool isLeader;
  final bool isMember;
  final List<GroupMemberModel> members;
  final DateTime createdAt;
  final DateTime? dissolvedAt;

  GroupFundModel({
    required this.id,
    required this.groupCode,
    required this.name,
    this.description,
    this.goalDescription,
    this.targetAmount,
    this.contributionRuleText,
    this.minContribution,
    this.maxWithdrawPerTxn,
    required this.leaderUserId,
    required this.leaderName,
    required this.leaderPhone,
    required this.accountId,
    this.balance = 0,
    required this.status,
    this.memberCount = 1,
    this.currentUserRole,
    this.isLeader = false,
    this.isMember = false,
    this.members = const [],
    required this.createdAt,
    this.dissolvedAt,
  });

  factory GroupFundModel.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List<dynamic>? ?? [];
    final memberList = rawMembers
        .map((m) => GroupMemberModel.fromJson(m as Map<String, dynamic>))
        .toList();

    return GroupFundModel(
      id: json['id'] as String? ?? '',
      groupCode: json['groupCode'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      goalDescription: json['goalDescription'] as String?,
      targetAmount: (json['targetAmount'] as num?)?.toInt(),
      contributionRuleText: json['contributionRuleText'] as String?,
      minContribution: (json['minContribution'] as num?)?.toInt(),
      maxWithdrawPerTxn: (json['maxWithdrawPerTxn'] as num?)?.toInt(),
      leaderUserId: json['leaderUserId'] as String? ?? '',
      leaderName: json['leaderName'] as String? ?? '',
      leaderPhone: json['leaderPhone'] as String? ?? '',
      accountId: json['accountId'] as String? ?? '',
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      status: json['status'] as String? ?? 'ACTIVE',
      memberCount: (json['memberCount'] as num?)?.toInt() ?? (memberList.isNotEmpty ? memberList.length : 1),
      currentUserRole: json['currentUserRole'] as String?,
      isLeader: json['isLeader'] as bool? ?? (json['currentUserRole'] == 'LEADER'),
      isMember: json['isMember'] as bool? ?? (json['currentUserRole'] != null),
      members: memberList,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      dissolvedAt: json['dissolvedAt'] != null
          ? DateTime.parse(json['dissolvedAt'] as String)
          : null,
    );
  }
}
