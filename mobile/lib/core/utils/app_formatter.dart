import 'package:intl/intl.dart';

/// Shared Vietnamese currency and number formatters.
class AppFormatter {
  AppFormatter._();

  static final NumberFormat _vndFormat = NumberFormat('#,###', 'vi_VN');

  static final RegExp _rawCurrencyPattern = RegExp(
    r'(?<![\d.,])([+-]?)(\d{4,})\s*(?:VND|VNĐ|đ)',
    caseSensitive: false,
  );

  /// Formats an integer or numeric amount using vi_VN thousands dots (`1.000.000`).
  static String number(num amount) => _vndFormat.format(amount.round());

  /// Formats an amount in standard wallet style (`1.000.000đ`).
  static String vnd(num amount) => '${number(amount)}đ';

  /// Formats a signed currency amount (`+100.000đ` or `-100.000đ`).
  static String signedVnd(num amount, {required bool isPositive}) =>
      '${isPositive ? '+' : '-'}${vnd(amount.abs())}';

  /// Normalizes backend notification text such as `+20000 VND` -> `+20.000đ`.
  static String formatNotificationText(String text) {
    if (text.isEmpty) return text;
    return text.replaceAllMapped(_rawCurrencyPattern, (match) {
      final sign = match.group(1) ?? '';
      final rawDigits = match.group(2);
      if (rawDigits == null) return match.group(0) ?? '';
      final parsed = int.tryParse(rawDigits);
      if (parsed == null) return match.group(0) ?? '';
      return '$sign${vnd(parsed)}';
    });
  }
}
