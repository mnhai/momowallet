import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../models/bank.dart';
import '../../models/bank_link_verify_response.dart';
import '../../providers/bank_provider.dart';
import '../../repositories/bank_repository.dart';
import '../../repositories/challenge_repository.dart';
import '../../widgets/mockup_widgets.dart';
import '../../widgets/pin_verification_dialog.dart';

class LinkBankScreen extends ConsumerStatefulWidget {
  const LinkBankScreen({super.key});

  @override
  ConsumerState<LinkBankScreen> createState() => _LinkBankScreenState();
}

class _LinkBankScreenState extends ConsumerState<LinkBankScreen> {
  final _formKey = GlobalKey<FormState>();
  final _accountNumberController = TextEditingController();
  final _accountHolderNameController = TextEditingController();

  BankModel? _selectedBank;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _accountNumberController.dispose();
    _accountHolderNameController.dispose();
    super.dispose();
  }

  String _sha256(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }

  Future<void> _handleVerifyAndLink() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedBank == null) {
      setState(() => _errorMessage = 'Vui lòng chọn ngân hàng');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final bankRepo = ref.read(bankRepositoryProvider);
      final challengeRepo = ref.read(challengeRepositoryProvider);

      // 1. Verify Bank Account
      final verifyRes = await bankRepo.verifyBankLink(
        bankCode: _selectedBank!.code,
        accountNumber: _accountNumberController.text.trim(),
        accountHolderName: _accountHolderNameController.text.trim().toUpperCase(),
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      // 2. Open PIN Verification Modal (SYS-01)
      final bindingHash = _sha256(verifyRes.verificationId);
      final pinResult = await PinVerificationDialog.show(
        context,
        title: 'Xác thực mã PIN',
        subtitle: 'Nhập mã PIN để hoàn tất liên kết tài khoản ngân hàng',
        onConfirm: (pin) async {
          // Verify challenge using PIN to get single-use X-Auth-Token
          final challengeResult = await challengeRepo.verifyChallenge(
            challengeId: verifyRes.challengeId,
            method: 'PIN',
            code: pin,
            bindingHash: bindingHash,
          );

          final authToken = challengeResult.authToken;
          if (authToken == null || authToken.isEmpty) {
            throw Exception('Không nhận được mã xác thực bảo mật');
          }

          // 3. Link Bank with authToken
          await ref.read(bankLinksProvider.notifier).linkBank(
            verificationId: verifyRes.verificationId,
            authToken: authToken,
          );
        },
      );

      if (pinResult == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Liên kết tài khoản ngân hàng thành công!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.toString().replaceAll('Exception:', '').trim();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final supportedBanksAsync = ref.watch(supportedBanksProvider);

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Liên kết ngân hàng',
        onBack: () => Navigator.of(context).pop(),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_errorMessage != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.red.shade200),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline, color: Colors.red, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(color: Colors.red, fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Bank Selector
                const Text(
                  'Chọn ngân hàng liên kết',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 8),
                supportedBanksAsync.when(
                  data: (banks) => DropdownButtonFormField<BankModel>(
                    value: _selectedBank,
                    decoration: InputDecoration(
                      hintText: 'Chọn ngân hàng',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    items: banks.map((b) {
                      return DropdownMenuItem<BankModel>(
                        value: b,
                        child: Row(
                          children: [
                            if (b.logoUrl != null && b.logoUrl!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Image.network(
                                  b.logoUrl!,
                                  width: 24,
                                  height: 24,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.account_balance, size: 24),
                                ),
                              )
                            else
                              const Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Icon(Icons.account_balance, size: 24),
                              ),
                            Text('${b.name} (${b.code})'),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      setState(() {
                        _selectedBank = val;
                      });
                    },
                    validator: (val) => val == null ? 'Vui lòng chọn ngân hàng' : null,
                  ),
                  loading: () => const LinearProgressIndicator(),
                  error: (err, _) => Text(
                    'Không thể tải danh sách ngân hàng: $err',
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
                const SizedBox(height: 20),

                // Account Number
                const Text(
                  'Số tài khoản ngân hàng',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _accountNumberController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: 'Nhập số tài khoản ngân hàng',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.credit_card),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Vui lòng nhập số tài khoản';
                    }
                    if (val.trim().length < 6) {
                      return 'Số tài khoản quá ngắn';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),

                // Account Holder Name
                const Text(
                  'Tên chủ tài khoản',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _accountHolderNameController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'NGUYEN VAN A (không dấu)',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    prefixIcon: const Icon(Icons.person),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Vui lòng nhập tên chủ tài khoản';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'Lưu ý: Tên chủ tài khoản ngân hàng phải trùng khớp với tên đã định danh eKYC trên ví.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                const SizedBox(height: 32),

                // Submit Button
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleVerifyAndLink,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          'Xác nhận liên kết',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
