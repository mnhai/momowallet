class AuthChallengeModel {
  final String challengeId;
  String get id => challengeId;
  final String status;
  final String? allowedMethods;
  final String? destinationMasked;
  final String? authToken;
  final int? authTokenExpiresIn;
  final int remainingAttempts;

  AuthChallengeModel({
    required this.challengeId,
    required this.status,
    this.allowedMethods,
    this.destinationMasked,
    this.authToken,
    this.authTokenExpiresIn,
    this.remainingAttempts = 5,
  });

  factory AuthChallengeModel.fromJson(Map<String, dynamic> json) {
    return AuthChallengeModel(
      challengeId: json['challengeId'] as String? ?? '',
      status: json['status'] as String? ?? 'CREATED',
      allowedMethods: json['allowedMethods'] as String?,
      destinationMasked: json['destinationMasked'] as String?,
      authToken: json['authToken'] as String?,
      authTokenExpiresIn: (json['authTokenExpiresIn'] as num?)?.toInt(),
      remainingAttempts: (json['remainingAttempts'] as num?)?.toInt() ?? 5,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'challengeId': challengeId,
      'status': status,
      'allowedMethods': allowedMethods,
      'destinationMasked': destinationMasked,
      'authToken': authToken,
      'authTokenExpiresIn': authTokenExpiresIn,
      'remainingAttempts': remainingAttempts,
    };
  }
}
