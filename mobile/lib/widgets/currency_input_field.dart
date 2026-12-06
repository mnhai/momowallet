import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/app_formatter.dart';

int parseVndAmount(String text) {
  final clean = text
      .replaceAll('.', '')
      .replaceAll(',', '')
      .replaceAll('đ', '')
      .replaceAll(' ', '')
      .trim();
  return int.tryParse(clean) ?? 0;
}

String formatVndAmount(int amount) {
  if (amount <= 0) return '0';
  return AppFormatter.number(amount);
}

class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final rawDigits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (rawDigits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final capped = rawDigits.length > 12 ? rawDigits.substring(0, 12) : rawDigits;
    final parsed = int.tryParse(capped);
    if (parsed == null) {
      return oldValue;
    }

    final formatted = AppFormatter.number(parsed);

    // Preserve cursor position relative to digits remaining to the right
    final cursorOffset = newValue.selection.extentOffset.clamp(0, newValue.text.length);
    final digitsToRight = newValue.text
        .substring(cursorOffset)
        .replaceAll(RegExp(r'[^0-9]'), '')
        .length;

    int newCursor = formatted.length;
    if (digitsToRight > 0) {
      int seenDigits = 0;
      for (int i = formatted.length - 1; i >= 0; i--) {
        if (RegExp(r'[0-9]').hasMatch(formatted[i])) {
          seenDigits++;
          if (seenDigits == digitsToRight) {
            newCursor = i;
            break;
          }
        }
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newCursor.clamp(0, formatted.length)),
    );
  }
}

class CurrencyInputField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final String? prefixLabel;
  final bool readOnly;
  final bool enabled;
  final bool hasError;
  final ValueChanged<String>? onChanged;
  final double fontSize;

  const CurrencyInputField({
    super.key,
    required this.controller,
    this.hintText = '0',
    this.prefixLabel,
    this.readOnly = false,
    this.enabled = true,
    this.hasError = false,
    this.onChanged,
    this.fontSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: enabled ? AppTheme.surface2 : AppTheme.surface1,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: hasError ? AppTheme.textDanger : AppTheme.borderStrong,
          width: hasError ? 1.0 : 0.5,
        ),
      ),
      child: Row(
        children: [
          if (prefixLabel != null) ...[
            Text(
              prefixLabel!,
              style: const TextStyle(fontSize: 13.5, color: AppTheme.textSecondary),
            ),
          ],
          Expanded(
            child: TextField(
              controller: controller,
              readOnly: readOnly,
              enabled: enabled,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsSeparatorInputFormatter()],
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: hintText,
                hintStyle: const TextStyle(fontSize: 14, color: AppTheme.textMuted),
              ),
              onChanged: onChanged,
            ),
          ),
          const SizedBox(width: 6),
          const Text(
            'đ',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
