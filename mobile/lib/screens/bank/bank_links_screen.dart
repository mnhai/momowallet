import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../models/bank_link.dart';
import '../../providers/bank_provider.dart';
import '../../repositories/bank_repository.dart';
import '../../repositories/challenge_repository.dart';
import '../../widgets/mockup_widgets.dart';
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

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(bankLinksProvider.notifier).fetchBankLinks();
    });
  }

  Future<void> _handleUnlink(BankLinkModel bankLink) async {
    final bankRepo = ref.read(bankRepositoryProvider);
    final challengeRepo = ref.read(challengeRepositoryProvider);

    try {
      final checkRes = await bankRepo.checkCanUnlink(bankLink.id);
      if (!checkRes.canUnlink) {
        if (!mounted) return;
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppTheme.surface2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            title: const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppTheme.textWarning, size: 20),
                SizedBox(width: 8),
                Text('Không thể hủy liên kết', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              ],
            ),
            content: Text(
              checkRes.reason ?? 'Không thể hủy liên kết khi còn giao dịch đang xử lý.',
              style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Đã hiểu', style: TextStyle(color: AppTheme.fillAccent)),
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

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Hủy liên kết tài khoản', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        content: Text(
          'Bạn có chắc chắn muốn hủy liên kết với tài khoản ${bankLink.bankName ?? bankLink.bankCode ?? ''} (${bankLink.accountNumberMasked}) không?',
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy bỏ', style: TextStyle(color: AppTheme.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.bgDanger,
              foregroundColor: AppTheme.textDanger,
              elevation: 0,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xác nhận hủy', style: TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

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

      final pinResult = await PinVerificationDialog.show(
        context,
        title: 'Xác thực hủy liên kết',
        subtitle: 'Nhập mã PIN để hoàn tất hủy liên kết với ${bankLink.bankName ?? bankLink.bankCode ?? ''}',
        onConfirm: (pin) async {
          final challengeRes = await challengeRepo.verifyChallenge(
            challengeId: challenge.id,
            method: 'PIN',
            code: pin,
            bindingHash: bindingHash,
          );

          if (challengeRes.status != 'VERIFIED') {
            throw Exception('Xác thực PIN thất bại. Vui lòng thử lại.');
          }

          final authToken = challengeRes.authToken;
          if (authToken == null || authToken.isEmpty) {
            throw Exception('Không nhận được mã xác thực bảo mật');
          }

          await bankRepo.unlinkBank(
            bankLinkId: bankLink.id,
            authToken: authToken,
          );
        },
      );

      if (pinResult == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hủy liên kết ngân hàng thành công!'),
            backgroundColor: AppTheme.textSuccess,
          ),
        );
        ref.read(bankLinksProvider.notifier).fetchBankLinks();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi hủy liên kết: ${e.toString().replaceAll('Exception:', '').trim()}'),
            backgroundColor: AppTheme.textDanger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bankLinksProvider);

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Ngân hàng liên kết',
        onBack: () => Navigator.of(context).pop(),
        rightAction: const MockupDotsAction(),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(bankLinksProvider.notifier).fetchBankLinks(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Danh sách ngân hàng liên kết
                if (state.links.isEmpty && !state.isLoading) ...[
                  // Hiển thị danh sách mẫu chuẩn mockup nếu chưa có data
                  _buildBankItem(
                    name: 'Vietcombank',
                    accountNumber: '****6789',
                    pillText: 'Đang liên kết',
                    pillType: MockupPillType.ok,
                    onTap: () {},
                  ),
                  _buildBankItem(
                    name: 'Techcombank',
                    accountNumber: '****1122',
                    pillText: 'Đang liên kết',
                    pillType: MockupPillType.ok,
                    onTap: () {},
                  ),
                  _buildBankItem(
                    name: 'BIDV',
                    accountNumber: '****3344',
                    pillText: 'Đang hủy',
                    pillType: MockupPillType.wn,
                    onTap: () {},
                  ),
                ] else ...[
                  ...state.links.map((link) {
                    final isPendingUnlink = link.status.toUpperCase() == 'PENDING_UNLINK';
                    return _buildBankItem(
                      name: link.bankName ?? link.bankCode ?? 'Ngân hàng',
                      accountNumber: link.accountNumberMasked,
                      pillText: isPendingUnlink ? 'Đang hủy' : 'Đang liên kết',
                      pillType: isPendingUnlink ? MockupPillType.wn : MockupPillType.ok,
                      onTap: () => _handleUnlink(link),
                    );
                  }),
                ],

                const SizedBox(height: 12),

                // Button Thêm ngân hàng (.b2)
                MockupSecondaryButton(
                  label: 'Thêm ngân hàng',
                  icon: Icons.add,
                  onPressed: () async {
                    final result = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => const LinkBankScreen()),
                    );
                    if (result == true) {
                      ref.read(bankLinksProvider.notifier).fetchBankLinks();
                    }
                  },
                ),

                const SizedBox(height: 14),

                // Banner ghi chú dưới (.warn)
                mockupWarningBanner('Không thể hủy liên kết khi còn giao dịch đang xử lý.'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBankItem({
    required String name,
    required String accountNumber,
    required String pillText,
    required MockupPillType pillType,
    required VoidCallback onTap,
  }) {
    return MockupListRow(
      icon: Icons.account_balance,
      title: name,
      subtitle: accountNumber,
      trailing: MockupStatusPill(
        text: pillText,
        type: pillType,
      ),
      onTap: onTap,
    );
  }
}
