class GroupMemberModel {
  final String id;
  final String userId;
  final String fullName;
  final String phone;
  final String role; // LEADER, MEMBER
  final String status; // ACTIVE, LEFT, REMOVED
  final DateTime joinedAt;

  GroupMemberModel({
    required this.id,
    required this.userId,
    required this.fullName,
    required this.phone,
    required this.role,
    required this.status,
    required this.joinedAt,
  });

  factory GroupMemberModel.fromJson(Map<String, dynamic> json) {
    return GroupMemberModel(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      role: json['role'] as String? ?? 'MEMBER',
      status: json['status'] as String? ?? 'ACTIVE',
      joinedAt: json['joinedAt'] != null
          ? DateTime.parse(json['joinedAt'] as String)
          : DateTime.now(),
    );
  }
}
