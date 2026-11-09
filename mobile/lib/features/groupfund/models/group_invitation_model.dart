class GroupInvitationModel {
  final String id;
  final String fundId;
  final String fundName;
  final String groupCode;
  final String inviterUserId;
  final String inviterName;
  final String inviteePhone;
  final String status;
  final DateTime expiresAt;
  final DateTime createdAt;

  GroupInvitationModel({
    required this.id,
    required this.fundId,
    required this.fundName,
    required this.groupCode,
    required this.inviterUserId,
    required this.inviterName,
    required this.inviteePhone,
    required this.status,
    required this.expiresAt,
    required this.createdAt,
  });

  factory GroupInvitationModel.fromJson(Map<String, dynamic> json) {
    return GroupInvitationModel(
      id: json['id'] as String? ?? '',
      fundId: json['fundId'] as String? ?? '',
      fundName: json['fundName'] as String? ?? '',
      groupCode: json['groupCode'] as String? ?? '',
      inviterUserId: json['inviterUserId'] as String? ?? '',
      inviterName: json['inviterName'] as String? ?? '',
      inviteePhone: json['inviteePhone'] as String? ?? '',
      status: json['status'] as String? ?? 'PENDING',
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'] as String)
          : DateTime.now(),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }
}
