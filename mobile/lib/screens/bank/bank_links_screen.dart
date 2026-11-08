import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../models/bank_link.dart';
import '../../providers/bank_provider.dart';
import '../../repositories/bank_repository.dart';
import '../../repositories/challenge_repository.dart';
import '../../widgets/pin_verification_dialog.dart';
import 'link_bank_screen.dart';

class BankLinksScreen extends ConsumerStatefulWidget {
  const BankLinksScreen({super.key});

  @override
  ConsumerState<BankLinksScreen> createState() => _BankLinksScreenState();
}

class _BankLinksScreenState extends ConsumerState<BankLinksScreen> {
  String _sha256(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }

  Future<void> _handleUnlink(BankLinkModel bankLink) async {
    final bankRepo = ref.read(bankRepositoryProvider);
    final challengeRepo = ref.read(challengeRepositoryProvider);

    // 1. Check if the bank link can be unlinked (e.g. pending transactions)
    try {
      final checkRes = await bankRepo.checkCanUnlink(bankLink.id);
      if (!checkRes.canUnlink) {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.orange),
                SizedBox(width: 8),
                Text('Không thể hủy liên kết'),
              ],
            ),
            content: Text(
              checkRes.reason ?? 'Tài khoản có giao dịch đang chờ xử lý. Vui lòng hoàn tất trước khi hủy liên kết.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Đã hiểu'),
              ),
            ],
          ),
        );
        return;
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi kiểm tra trạng thái liên kết: $e')),
      );
      return;
    }

    if (!mounted) return;

    // 2. Confirm dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hủy liên kết tài khoản'),
        content: Text(
          'Bạn có chắc chắn muốn hủy liên kết với tài khoản ${bankLink.bankName ?? bankLink.bankCode ?? ''} (${bankLink.accountNumberMasked}) không?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy bỏ'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xác nhận hủy', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    // 3. Create Challenge SYS-01 for UNLINK_BANK
    final bindingHash = _sha256(bankLink.id);
    try {
      final challenge = await challengeRepo.createChallenge(
        subjectType: 'BANK_LINK',
        subjectId: bankLink.id,
        purpose: 'UNLINK_BANK',
        allowedMethods: 'PIN,OTP',
        bindingHash: bindingHash,
      );

      if (!mounted) return;

      // 4. Prompt for PIN verification
      final pinResult = await PinVerificationDialog.show(
        context,
        title: 'Xác thực hủy liên kết',
        subtitle: 'Nhập mã PIN để hoàn tất hủy liên kết ngân hàng',
        onConfirm: (pin) async {
          final challengeResult = await challengeRepo.verifyChallenge(
            challengeId: challenge.challengeId,
            method: 'PIN',
            code: pin,
            bindingHash: bindingHash,
          );

          final authToken = challengeResult.authToken;
          if (authToken == null || authToken.isEmpty) {
            throw Exception('Không nhận được mã xác thực bảo mật');
          }

          // 5. Perform unlink
          await ref.read(bankLinksProvider.notifier).unlinkBank(
            bankLinkId: bankLink.id,
            authToken: authToken,
          );
        },
      );

      if (pinResult == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hủy liên kết ngân hàng thành công!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi hủy liên kết: ${e.toString().replaceAll('Exception:', '').trim()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bankLinksProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tài khoản ngân hàng liên kết'),
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(bankLinksProvider.notifier).fetchBankLinks(),
        child: state.isLoading && state.links.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : state.links.isEmpty
                ? _buildEmptyState()
                : _buildLinksList(state.links),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: ElevatedButton.icon(
            onPressed: () async {
              final result = await Navigator.of(context).push<bool>(
                MaterialPageRoute(builder: (_) => const LinkBankScreen()),
              );
              if (result == true) {
                ref.read(bankLinksProvider.notifier).fetchBankLinks();
              }
            },
            icon: const Icon(Icons.add),
            label: const Text(
              'Liên kết tài khoản mới',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.account_balance_wallet_outlined, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text(
              'Chưa có tài khoản ngân hàng nào',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Liên kết tài khoản ngân hàng để nạp rút tiền nhanh chóng và an toàn.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLinksList(List<BankLinkModel> links) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: links.length,
      itemBuilder: (context, index) {
        final link = links[index];
        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (link.logoUrl != null && link.logoUrl!.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          link.logoUrl!,
                          width: 40,
                          height: 40,
                          errorBuilder: (_, __, ___) => const Icon(Icons.account_balance, size: 40),
                        ),
                      )
                    else
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.account_balance, color: Colors.blue),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            link.bankName ?? link.bankCode ?? 'Ngân hàng',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            link.accountNumberMasked,
                            style: TextStyle(color: Colors.grey.shade700, fontSize: 14, letterSpacing: 1.2),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: const Text(
                        'Đã liên kết',
                        style: TextStyle(fontSize: 11, color: Colors.green, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Chủ tài khoản', style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
                        const SizedBox(height: 2),
                        Text(
                          link.accountHolderName,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _handleUnlink(link),
                      icon: const Icon(Icons.link_off, size: 16, color: Colors.red),
                      label: const Text('Hủy liên kết', style: TextStyle(color: Colors.red, fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
