import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class RecentRecipient {
  final String phone;
  final String fullName;
  final String phoneMasked;

  const RecentRecipient({
    required this.phone,
    required this.fullName,
    required this.phoneMasked,
  });

  factory RecentRecipient.fromJson(Map<String, dynamic> json) {
    return RecentRecipient(
      phone: json['phone'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      phoneMasked: json['phoneMasked'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'phone': phone,
        'fullName': fullName,
        'phoneMasked': phoneMasked,
      };

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'NN';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

final recentRecipientsProvider =
    StateNotifierProvider<RecentRecipientsNotifier, List<RecentRecipient>>((ref) {
  return RecentRecipientsNotifier();
});

class RecentRecipientsNotifier extends StateNotifier<List<RecentRecipient>> {
  static const String _storageKey = 'recent_transfer_recipients';
  static const int _maxItems = 5;

  final FlutterSecureStorage _storage;

  RecentRecipientsNotifier({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage(),
        super(const []) {
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await _storage.read(key: _storageKey);
      if (raw == null || raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      final parsed = decoded
          .whereType<Map>()
          .map((e) => RecentRecipient.fromJson(Map<String, dynamic>.from(e)))
          .where((r) => r.phone.isNotEmpty && r.fullName.isNotEmpty)
          .take(_maxItems)
          .toList();
      if (mounted) {
        state = parsed;
      }
    } catch (_) {
      // Safe fallback when secure storage is empty or inaccessible
    }
  }

  String _maskPhone(String phone) {
    if (phone.length < 7) return phone;
    return '${phone.substring(0, 3)}****${phone.substring(phone.length - 3)}';
  }

  Future<void> record({
    required String phone,
    required String fullName,
    String? phoneMasked,
  }) async {
    final normalizedPhone = phone.replaceAll(RegExp(r'\s+'), '').trim();
    final cleanName = fullName.trim();
    if (normalizedPhone.isEmpty || cleanName.isEmpty) return;

    final entry = RecentRecipient(
      phone: normalizedPhone,
      fullName: cleanName,
      phoneMasked: (phoneMasked != null && phoneMasked.trim().isNotEmpty)
          ? phoneMasked.trim()
          : _maskPhone(normalizedPhone),
    );

    final updated = [
      entry,
      ...state.where((item) => item.phone != normalizedPhone),
    ].take(_maxItems).toList();

    state = updated;

    try {
      await _storage.write(
        key: _storageKey,
        value: jsonEncode(updated.map((e) => e.toJson()).toList()),
      );
    } catch (_) {
      // Ignore storage write error so transfer flow stays unaffected
    }
  }
}
