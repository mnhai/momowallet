class GroupActivityModel {
  final int id;
  final String fundId;
  final String eventType;
  final String actorUserId;
  final String actorName;
  final String? targetUserId;
  final String? targetName;
  final int? amount;
  final String? transactionId;
  final String? meta;
  final DateTime createdAt;

  GroupActivityModel({
    required this.id,
    required this.fundId,
    required this.eventType,
    required this.actorUserId,
    required this.actorName,
    this.targetUserId,
    this.targetName,
    this.amount,
    this.transactionId,
    this.meta,
    required this.createdAt,
  });

  factory GroupActivityModel.fromJson(Map<String, dynamic> json) {
    return GroupActivityModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fundId: json['fundId'] as String? ?? '',
      eventType: json['eventType'] as String? ?? '',
      actorUserId: json['actorUserId'] as String? ?? '',
      actorName: json['actorName'] as String? ?? 'Thành viên',
      targetUserId: json['targetUserId'] as String?,
      targetName: json['targetName'] as String?,
      amount: (json['amount'] as num?)?.toInt(),
      transactionId: json['transactionId'] as String?,
      meta: json['meta'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }
}
