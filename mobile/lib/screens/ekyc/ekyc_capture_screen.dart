import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../providers/ekyc_provider.dart';
import '../../widgets/mockup_widgets.dart';
import 'ekyc_result_screen.dart';

class EkycCaptureScreen extends ConsumerStatefulWidget {
  const EkycCaptureScreen({super.key});

  @override
  ConsumerState<EkycCaptureScreen> createState() => _EkycCaptureScreenState();
}

class _EkycCaptureScreenState extends ConsumerState<EkycCaptureScreen> {
  int _currentStepIndex = 0; // 0: FRONT, 1: BACK, 2: SELFIE
  int _maxUnlockedStep = 0;

  final List<String> _stepNames = ['Mặt trước', 'Mặt sau', 'Chân dung'];

  Future<void> _handleUseMockImage() async {
    final notifier = ref.read(ekycProvider.notifier);

    try {
      if (_currentStepIndex == 0) {
        await notifier.uploadSlot(
          slot: 'FRONT',
          simulatedPath: '/uploads/demo_cccd_front.jpg',
        );
        if (!mounted) return;
        setState(() {
          if (_maxUnlockedStep < 1) _maxUnlockedStep = 1;
          _currentStepIndex = 1;
        });
      } else if (_currentStepIndex == 1) {
        await notifier.uploadSlot(
          slot: 'BACK',
          simulatedPath: '/uploads/demo_cccd_back.jpg',
        );
        if (!mounted) return;
        setState(() {
          if (_maxUnlockedStep < 2) _maxUnlockedStep = 2;
          _currentStepIndex = 2;
        });
      } else {
        final state = ref.read(ekycProvider);
        if (state.missingSlots.contains('FRONT')) {
          await notifier.uploadSlot(
            slot: 'FRONT',
            simulatedPath: '/uploads/demo_cccd_front.jpg',
          );
        }
        if (state.missingSlots.contains('BACK')) {
          await notifier.uploadSlot(
            slot: 'BACK',
            simulatedPath: '/uploads/demo_cccd_back.jpg',
          );
        }
        await notifier.uploadSlot(
          slot: 'SELFIE',
          simulatedPath: '/uploads/demo_selfie.jpg',
        );
        final profile = await notifier.submit();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => EkycResultScreen(profile: profile),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => EkycResultScreen(
            errorText: e.toString().replaceAll('Exception:', '').trim(),
          ),
        ),
      );
    }
  }

  Future<void> _handleSkipAllDemo() async {
    try {
      final profile = await ref.read(ekycProvider.notifier).completeDemoEkyc();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => EkycResultScreen(profile: profile),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => EkycResultScreen(
            errorText: e.toString().replaceAll('Exception:', '').trim(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ekycState = ref.watch(ekycProvider);

    return Scaffold(
      backgroundColor: AppTheme.surface2,
      appBar: MockupHeader(
        title: 'Định danh mẫu (eKYC)',
        onBack: () => Navigator.of(context).pop(),
        rightAction: const MockupDotsAction(),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Stepper chips: 1 Mặt trước · 2 Mặt sau · 3 Chân dung
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: List.generate(3, (index) {
                  final isSelected = index == _currentStepIndex;
                  final isUnlocked = index <= _maxUnlockedStep;
                  final label = '${index + 1}  ${_stepNames[index]}';
                  return Opacity(
                    opacity: isUnlocked ? 1.0 : 0.45,
                    child: MockupChip(
                      label: label,
                      isSelected: isSelected,
                      onTap: (ekycState.isLoading || !isUnlocked)
                          ? () {}
                          : () => setState(() => _currentStepIndex = index),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 10),

              mockupWarningBanner(
                'Môi trường thử nghiệm: Không cần máy ảnh. Nhấn xác nhận để dùng dữ liệu mẫu cho bước này.',
              ),

              const SizedBox(height: 12),

              // Mock Document / Portrait Preview Card
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface0,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderStrong, width: 0.5),
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: const BoxDecoration(
                            color: AppTheme.bgAccent,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _currentStepIndex == 2
                                ? Icons.face_retouching_natural
                                : (_currentStepIndex == 1
                                    ? Icons.flip_to_back_rounded
                                    : Icons.badge_outlined),
                            size: 30,
                            color: AppTheme.textAccent,
                          ),
                        ),
                        const SizedBox(height: 14),
                        MockupStatusPill(
                          text: 'Ảnh mẫu hợp lệ · Bước ${_currentStepIndex + 1}/3',
                          type: MockupPillType.ok,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _currentStepIndex == 0
                              ? 'CCCD mặt trước (mẫu)'
                              : (_currentStepIndex == 1
                                  ? 'CCCD mặt sau (mẫu)'
                                  : 'Ảnh chân dung (mẫu)'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Họ tên: NGUYEN VAN A\nSố CCCD: 001200012345 · Độ khớp: 98.5%',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 14),

              MockupPrimaryButton(
                label: _currentStepIndex == 2
                    ? 'Xác nhận & Hoàn tất định danh'
                    : 'Dùng ảnh mẫu (Bước ${_currentStepIndex + 1}/3)',
                icon: _currentStepIndex == 2 ? Icons.verified_rounded : Icons.check_circle_outline,
                isLoading: ekycState.isLoading,
                onPressed: ekycState.isLoading ? null : _handleUseMockImage,
              ),

              const SizedBox(height: 8),

              MockupSecondaryButton(
                label: 'Bỏ qua các bước & Định danh nhanh',
                onPressed: ekycState.isLoading ? null : _handleSkipAllDemo,
              ),

              const SizedBox(height: 10),

              const Center(
                child: Text(
                  'Chế độ thử nghiệm · Dữ liệu giả lập tự động',
                  style: TextStyle(fontSize: 10.5, color: AppTheme.textMuted),
                ),
              ),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}
