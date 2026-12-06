import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/app_feedback.dart';
import '../../providers/auth_provider.dart';
import 'register_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final success = await ref.read(authStateProvider.notifier).login(
      phone: _phoneController.text.trim(),
      password: _passwordController.text,
    );

    setState(() {
      _isLoading = false;
    });

    if (success && mounted) {
      AppFeedback.showSuccess(context, 'Đăng nhập thành công!');
    }
  }

  Future<void> _handleBiometricLogin() async {
    AppFeedback.showInfo(
      context,
      'Đăng nhập sinh trắc học chưa được bật trên thiết bị này. Vui lòng dùng mật khẩu.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isLocked = authState.status == AuthStatus.locked ||
        authState.errorCode == 'LOGIN_TEMP_LOCKED';

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 16),

                        // Logo và tiêu đề chuẩn mockup: .ic 44px + Chào mừng trở lại
                        Center(
                          child: Column(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: const BoxDecoration(
                                  color: AppTheme.bgAccent,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.account_balance_wallet,
                                  size: 22,
                                  color: AppTheme.textAccent,
                                ),
                              ),
                              const Text(
                                'Chào mừng trở lại',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Đăng nhập để tiếp tục',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Banner lỗi khóa tài khoản
                        if (isLocked)
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppTheme.bgWarning,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, color: AppTheme.textWarning, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    authState.errorMessage ?? 'Tài khoản bị tạm khóa 15 phút do nhập sai 5 lần.',
                                    style: const TextStyle(fontSize: 11, color: AppTheme.textWarning, fontWeight: FontWeight.w500),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else if (authState.errorMessage != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppTheme.bgDanger,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline, color: AppTheme.textDanger, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    authState.errorMessage!,
                                    style: const TextStyle(fontSize: 11, color: AppTheme.textDanger),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Input: Số điện thoại hoặc email (.in)
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Số điện thoại hoặc email',
                            hintStyle: const TextStyle(fontSize: 13.5, color: AppTheme.textMuted),
                            suffixIcon: const Icon(Icons.person_outline, size: 20, color: AppTheme.textSecondary),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: AppTheme.borderStrong, width: 0.5),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: AppTheme.borderStrong, width: 0.5),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: AppTheme.fillAccent, width: 1.0),
                            ),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty ? 'Vui lòng nhập số điện thoại' : null,
                        ),

                        const SizedBox(height: 10),

                        // Input: Mật khẩu (.in)
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          style: const TextStyle(fontSize: 14, color: AppTheme.textPrimary),
                          decoration: InputDecoration(
                            hintText: 'Mật khẩu',
                            hintStyle: const TextStyle(fontSize: 13.5, color: AppTheme.textMuted),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword ? 'Hiện mật khẩu' : 'Ẩn mật khẩu',
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                size: 20,
                                color: AppTheme.textSecondary,
                              ),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: AppTheme.borderStrong, width: 0.5),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: AppTheme.borderStrong, width: 0.5),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: AppTheme.fillAccent, width: 1.0),
                            ),
                          ),
                          validator: (value) =>
                              value == null || value.isEmpty ? 'Vui lòng nhập mật khẩu' : null,
                        ),

                        const SizedBox(height: 8),

                        // Quên mật khẩu? (Right-aligned, textAccent)
                        Align(
                          alignment: Alignment.centerRight,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(6),
                            onTap: () {
                              AppFeedback.showInfo(
                                context,
                                'Chức năng Quên mật khẩu đang được xử lý.',
                              );
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                              child: Text(
                                'Quên mật khẩu?',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textAccent,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 14),

                        // Nút Đăng nhập (.bt)
                        ElevatedButton(
                          onPressed: (_isLoading || isLocked) ? null : _handleLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.fillAccent,
                            foregroundColor: AppTheme.onAccent,
                            elevation: 0,
                            minimumSize: const Size(double.infinity, 46),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Đăng nhập', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                        ),

                        // Nút Dùng FaceID hoặc vân tay (.b2) — chỉ hiển thị trên thiết bị di động native
                        if (!kIsWeb) ...[
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: (_isLoading || isLocked) ? null : _handleBiometricLogin,
                            icon: const Icon(Icons.fingerprint, size: 18, color: AppTheme.textPrimary),
                            label: const Text(
                              'Dùng FaceID hoặc vân tay',
                              style: TextStyle(fontSize: 12, color: AppTheme.textPrimary),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              side: const BorderSide(color: AppTheme.borderStrong, width: 0.5),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],

                        const SizedBox(height: 14),

                        // Chưa có tài khoản? Đăng ký
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Chưa có tài khoản? ',
                              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                            ),
                            InkWell(
                              borderRadius: BorderRadius.circular(6),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(builder: (context) => const RegisterScreen()),
                                );
                              },
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                                child: Text(
                                  'Đăng ký',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textAccent,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Footer notice: "Sai 5 lần sẽ bị khóa 15 phút"
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Sai 5 lần sẽ bị khóa 15 phút',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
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
