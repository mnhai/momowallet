class UnlinkCheckResponse {
  final bool canUnlink;
  final String? reason;

  UnlinkCheckResponse({
    required this.canUnlink,
    this.reason,
  });

  factory UnlinkCheckResponse.fromJson(Map<String, dynamic> json) {
    return UnlinkCheckResponse(
      canUnlink: json['canUnlink'] as bool? ?? false,
      reason: json['reason'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'canUnlink': canUnlink,
      'reason': reason,
    };
  }
}
