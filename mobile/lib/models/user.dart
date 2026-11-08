class UserModel {
  final String id;
  final String phone;
  final String? email;
  final String fullName;
  final String status;
  final String ekycStatus;
  final bool hasPin;
  final bool biometricLoginEnabled;
  final bool pushEnabled;
  final DateTime? createdAt;

  UserModel({
    required this.id,
    required this.phone,
    this.email,
    required this.fullName,
    required this.status,
    required this.ekycStatus,
    required this.hasPin,
    required this.biometricLoginEnabled,
    required this.pushEnabled,
    this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String?,
      fullName: json['fullName'] as String? ?? '',
      status: json['status'] as String? ?? 'ACTIVE',
      ekycStatus: json['ekycStatus'] as String? ?? 'NONE',
      hasPin: json['hasPin'] as bool? ?? false,
      biometricLoginEnabled: json['biometricLoginEnabled'] as bool? ?? false,
      pushEnabled: json['pushEnabled'] as bool? ?? true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone': phone,
      'email': email,
      'fullName': fullName,
      'status': status,
      'ekycStatus': ekycStatus,
      'hasPin': hasPin,
      'biometricLoginEnabled': biometricLoginEnabled,
      'pushEnabled': pushEnabled,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  UserModel copyWith({
    String? id,
    String? phone,
    String? email,
    String? fullName,
    String? status,
    String? ekycStatus,
    bool? hasPin,
    bool? biometricLoginEnabled,
    bool? pushEnabled,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      status: status ?? this.status,
      ekycStatus: ekycStatus ?? this.ekycStatus,
      hasPin: hasPin ?? this.hasPin,
      biometricLoginEnabled: biometricLoginEnabled ?? this.biometricLoginEnabled,
      pushEnabled: pushEnabled ?? this.pushEnabled,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
