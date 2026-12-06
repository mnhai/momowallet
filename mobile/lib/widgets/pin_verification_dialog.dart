import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'mockup_widgets.dart';

class PinVerificationDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool isStepUpAuth;
  final String phoneMasked;
  final Future<void> Function(String pin) onConfirm;

  const PinVerificationDialog({
    super.key,
    this.title = 'Nhập mã PIN',
    this.subtitle = 'Vui lòng nhập mã PIN gồm 6 số để xác thực',
    this.isStepUpAuth = false,
    this.phoneMasked = '****4567',
    required this.onConfirm,
  });

  static Future<bool?> show(
    BuildContext context, {
    String title = 'Nhập mã PIN',
    String subtitle = 'Vui lòng nhập mã PIN gồm 6 số để xác thực',
    bool isStepUpAuth = false,
    String phoneMasked = '****4567',
    required Future<void> Function(String pin) onConfirm,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PinVerificationDialog(
        title: title,
        subtitle: subtitle,
        isStepUpAuth: isStepUpAuth,
        phoneMasked: phoneMasked,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<PinVerificationDialog> createState() => _PinVerificationDialogState();
}

class _PinVerificationDialogState extends State<PinVerificationDialog> {
  String _pin = '';
  bool _isLoading = false;
  String? _errorMessage;
  int _selectedMethodIndex = 0; // 0: OTP, 1: PIN, 2: Sinh trắc

  void _onKeyPressed(String key) {
    if (_isLoading) return;
    if (_pin.length < 6) {
      setState(() {
        _errorMessage = null;
        _pin += key;
      });
      if (_pin.length == 6 && !widget.isStepUpAuth) {
        _submitPin(_pin);
      }
    }
  }

  void _onBackspace() {
    if (_isLoading || _pin.isEmpty) return;
    setState(() {
      _errorMessage = null;
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  Future<void> _submitPin(String pin) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await widget.onConfirm(pin);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _pin = '';
          _isLoading = false;
          _errorMessage = e.toString().replaceAll('Exception:', '').trim();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface2,
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).padding.bottom + 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderStrong,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Title (.hd)
          Text(
            widget.isStepUpAuth ? 'Xác thực giao dịch' : widget.title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),

          // Subtitle
          Text(
            widget.isStepUpAuth
                ? 'Nhập mã OTP gửi tới ${widget.phoneMasked}'
                : widget.subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 14),

          // Digits display (boxes)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(6, (index) {
              final isFilled = index < _pin.length;
              final digit = isFilled ? _pin[index] : '';

              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 34,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.surface1,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: index == _pin.length ? AppTheme.fillAccent : AppTheme.borderStrong,
                    width: index == _pin.length ? 1.5 : 0.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    widget.isStepUpAuth ? digit : (isFilled ? '•' : ''),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              );
            }),
          ),

          if (widget.isStepUpAuth) ...[
            const SizedBox(height: 12),
            // Chips: OTP · PIN · Sinh trắc
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                MockupChip(
                  label: 'OTP',
                  isSelected: _selectedMethodIndex == 0,
                  onTap: () => setState(() => _selectedMethodIndex = 0),
                ),
                const SizedBox(width: 8),
                MockupChip(
                  label: 'PIN',
                  isSelected: _selectedMethodIndex == 1,
                  onTap: () => setState(() => _selectedMethodIndex = 1),
                ),
                const SizedBox(width: 8),
                MockupChip(
                  label: 'Sinh trắc',
                  isSelected: _selectedMethodIndex == 2,
                  onTap: () => setState(() => _selectedMethodIndex = 2),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Gửi lại sau 00:42 · hiệu lực 05:00',
              style: TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 12),
            MockupPrimaryButton(
              label: 'Xác nhận',
              isLoading: _isLoading,
              onPressed: _pin.isNotEmpty ? () => _submitPin(_pin) : null,
            ),
            const SizedBox(height: 8),
          ],

          if (_errorMessage != null) ...[
            const SizedBox(height: 6),
            Text(
              _errorMessage!,
              style: const TextStyle(color: AppTheme.textDanger, fontSize: 11),
            ),
          ],

          if (!_isLoading) ...[
            const SizedBox(height: 8),
            _buildKeypad(),
          ] else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.fillAccent),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildKeypad() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['1', '2', '3'].map(_buildKey).toList(),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['4', '5', '6'].map(_buildKey).toList(),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: ['7', '8', '9'].map(_buildKey).toList(),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(width: 60, height: 42),
            _buildKey('0'),
            SizedBox(
              width: 60,
              height: 42,
              child: IconButton(
                icon: const Icon(Icons.backspace_outlined, size: 18, color: AppTheme.textSecondary),
                onPressed: _onBackspace,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKey(String number) {
    return SizedBox(
      width: 60,
      height: 42,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(21),
          onTap: () => _onKeyPressed(number),
          child: Center(
            child: Text(
              number,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
