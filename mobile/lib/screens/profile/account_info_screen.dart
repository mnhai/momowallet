import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../repositories/user_repository.dart';
import '../../widgets/mockup_widgets.dart';

class AccountInfoScreen extends ConsumerStatefulWidget {
  const AccountInfoScreen({super.key});

  @override
  ConsumerState<AccountInfoScreen> createState() => _AccountInfoScreenState();
}

class _AccountInfoScreenState extends ConsumerState<AccountInfoScreen> {
  bool _isSaving = false;

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String _shortId(String id) {
    if (id.length <= 12) return id;
    return '${id.substring(0, 8)}...${id.substring(id.length - 4)}';
  }

  Future<void> _showEditProfileSheet(UserModel user) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surface2,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _EditProfileSheet(user: user),
    );

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('Đã cập nhật thông tin tài khoản')),
        );
    }
  }

  Future<void> _toggleSetting({
    bool? biometricLoginEnabled,
    bool? pushEnabled,
  }) async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(userRepositoryProvider).updateSettings(
            biometricLoginEnabled: biometricLoginEnabled,
            pushEnabled: pushEnabled,
          );
      await ref.read(authStateProvider.notifier).refreshProfile();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(content: Text('Đã cập nhật cài đặt bảo mật')),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text('Lỗi cập nhật: ${e.toString().replaceAll('Exception:', '').trim()}'),
            backgroundColor: AppTheme.textDanger,
          ),
        );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).user;

    if (user == null) {
      return Scaffold(
        backgroundColor: AppTheme.surface2,
        appBar: MockupHeader(
          title: 'Thông tin tài khoản',
          onBack: () => Navigator.of(context).pop(),
        ),
        body: const Center(
          child: Text(
            'Không tìm thấy thông tin tài khoản',
            style: TextStyle(fontSize: 12.5, color: AppTheme.textSecondary),
          ),
        ),
      );
    }

    final isVerified = user.ekycStatus.toUpperCase() == 'VERIFIED';
    final createdAtStr = user.createdAt != null
        ? DateFormat('dd/MM/yyyy').format(user.createdAt!.toLocal())
        : '--';

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Thông tin tài khoản',
        onBack: () => Navigator.of(context).pop(),
        rightAction: IconButton(
          icon: const Icon(Icons.edit_outlined, size: 18, color: AppTheme.textAccent),
          tooltip: 'Chỉnh sửa hồ sơ',
          onPressed: () => _showEditProfileSheet(user),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Identity Header Card
              MockupCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                child: Column(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: const BoxDecoration(
                        color: AppTheme.bgAccent,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          _initials(user.fullName),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textAccent,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      user.fullName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user.phone,
                      style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        MockupStatusPill(
                          text: isVerified ? 'Đã định danh eKYC' : 'Chưa eKYC',
                          type: isVerified ? MockupPillType.ok : MockupPillType.wn,
                        ),
                        MockupStatusPill(
                          text: user.status.toUpperCase() == 'ACTIVE' ? 'Đang hoạt động' : user.status,
                          type: user.status.toUpperCase() == 'ACTIVE'
                              ? MockupPillType.accent
                              : MockupPillType.er,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Personal Info Card
              const MockupSectionTitle(title: 'Thông tin cá nhân'),
              MockupCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    _buildWrappedRow('Họ và tên', user.fullName),
                    const Divider(height: 16, color: AppTheme.border),
                    _buildWrappedRow('Số điện thoại', user.phone),
                    const Divider(height: 16, color: AppTheme.border),
                    _buildWrappedRow(
                      'Email',
                      (user.email != null && user.email!.isNotEmpty)
                          ? user.email!
                          : 'Chưa cập nhật',
                    ),
                    const Divider(height: 16, color: AppTheme.border),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Mã tài khoản',
                          style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _shortId(user.id),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: user.id));
                                ScaffoldMessenger.of(context)
                                  ..clearSnackBars()
                                  ..showSnackBar(
                                    const SnackBar(content: Text('Đã sao chép mã tài khoản')),
                                  );
                              },
                              child: const Icon(
                                Icons.copy_rounded,
                                size: 14,
                                color: AppTheme.textAccent,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const Divider(height: 16, color: AppTheme.border),
                    _buildWrappedRow('Ngày tham gia', createdAtStr),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // Security & Preferences Card
              const MockupSectionTitle(title: 'Bảo mật & Cài đặt'),
              MockupCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Mã PIN giao dịch',
                          style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                        ),
                        MockupStatusPill(
                          text: user.hasPin ? 'Đã thiết lập' : 'Chưa thiết lập',
                          type: user.hasPin ? MockupPillType.ok : MockupPillType.wn,
                        ),
                      ],
                    ),
                    const Divider(height: 16, color: AppTheme.border),
                    InkWell(
                      onTap: () => Navigator.pushNamed(context, '/ekyc'),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Hồ sơ định danh (eKYC)',
                            style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isVerified ? 'Xem hồ sơ' : 'Định danh ngay',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.textAccent,
                                ),
                              ),
                              const SizedBox(width: 2),
                              const Icon(
                                Icons.chevron_right_rounded,
                                size: 16,
                                color: AppTheme.textAccent,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 16, color: AppTheme.border),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Thông báo đẩy',
                          style: TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                        ),
                        SizedBox(
                          height: 26,
                          child: Switch.adaptive(
                            value: user.pushEnabled,
                            activeTrackColor: AppTheme.fillAccent,
                            onChanged: _isSaving
                                ? null
                                : (val) => _toggleSetting(pushEnabled: val),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16, color: AppTheme.border),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Đăng nhập sinh trắc học',
                          style: TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                        ),
                        SizedBox(
                          height: 26,
                          child: Switch.adaptive(
                            value: user.biometricLoginEnabled,
                            activeTrackColor: AppTheme.fillAccent,
                            onChanged: _isSaving
                                ? null
                                : (val) => _toggleSetting(biometricLoginEnabled: val),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              MockupPrimaryButton(
                label: 'Chỉnh sửa thông tin',
                icon: Icons.edit_outlined,
                onPressed: () => _showEditProfileSheet(user),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWrappedRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _EditProfileSheet extends ConsumerStatefulWidget {
  final UserModel user;

  const _EditProfileSheet({required this.user});

  @override
  ConsumerState<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<_EditProfileSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  bool _submitting = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user.fullName);
    _emailController = TextEditingController(text: widget.user.email ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final fullName = _nameController.text.trim();
    final email = _emailController.text.trim();
    if (fullName.isEmpty) {
      setState(() => _errorText = 'Vui lòng nhập họ và tên');
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      await ref.read(userRepositoryProvider).updateProfile(
            fullName: fullName,
            email: email.isEmpty ? null : email,
          );
      await ref.read(authStateProvider.notifier).refreshProfile();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _errorText = e.toString().replaceAll('Exception:', '').trim();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14,
        14,
        14,
        MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Chỉnh sửa thông tin tài khoản',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Họ và tên',
            style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 4),
          MockupTextField(
            controller: _nameController,
            hint: 'Nhập họ và tên',
          ),
          const SizedBox(height: 10),
          const Text(
            'Email',
            style: TextStyle(fontSize: 11.5, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 4),
          MockupTextField(
            controller: _emailController,
            hint: 'Nhập địa chỉ email',
            keyboardType: TextInputType.emailAddress,
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorText!,
              style: const TextStyle(fontSize: 11, color: AppTheme.textDanger),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: MockupSecondaryButton(
                  label: 'Hủy',
                  onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: MockupPrimaryButton(
                  label: 'Lưu thay đổi',
                  isLoading: _submitting,
                  onPressed: _submitting ? null : _handleSave,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
