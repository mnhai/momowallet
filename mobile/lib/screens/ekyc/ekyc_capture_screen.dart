import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/ekyc_provider.dart';
import 'ekyc_result_screen.dart';

class EkycCaptureScreen extends ConsumerStatefulWidget {
  const EkycCaptureScreen({super.key});

  @override
  ConsumerState<EkycCaptureScreen> createState() => _EkycCaptureScreenState();
}

class _EkycCaptureScreenState extends ConsumerState<EkycCaptureScreen> {
  int _currentStepIndex = 0; // 0: FRONT, 1: BACK, 2: SELFIE

  final List<Map<String, String>> _steps = [
    {
      'slot': 'FRONT',
      'title': 'Mặt trước CCCD',
      'desc': 'Đặt mặt trước CCCD nằm trọn trong khung hình',
    },
    {
      'slot': 'BACK',
      'title': 'Mặt sau CCCD',
      'desc': 'Đặt mặt sau CCCD nằm trọn trong khung hình',
    },
    {
      'slot': 'SELFIE',
      'title': 'Ảnh chân dung',
      'desc': 'Giữ điện thoại thẳng trước mặt, ánh sáng đầy đủ',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final ekycState = ref.watch(ekycProvider);
    final currentStep = _steps[_currentStepIndex];
    final slot = currentStep['slot']!;

    String? currentImage;
    if (slot == 'FRONT') currentImage = ekycState.frontImagePath;
    if (slot == 'BACK') currentImage = ekycState.backImagePath;
    if (slot == 'SELFIE') currentImage = ekycState.selfieImagePath;

    return Scaffold(
      appBar: AppBar(
        title: Text('Bước ${_currentStepIndex + 1}/3: ${currentStep['title']}'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Progress row
              Row(
                children: List.generate(3, (index) {
                  final isDone = (index == 0 && ekycState.frontImagePath != null) ||
                      (index == 1 && ekycState.backImagePath != null) ||
                      (index == 2 && ekycState.selfieImagePath != null);
                  final isCurrent = index == _currentStepIndex;

                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      height: 6,
                      decoration: BoxDecoration(
                        color: isDone
                            ? Colors.green
                            : isCurrent
                                ? Colors.blueAccent
                                : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 20),

              Text(
                currentStep['desc']!,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade700, fontSize: 14),
              ),
              const SizedBox(height: 16),

              // Camera viewfinder / preview area
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: currentImage != null ? Colors.green : Colors.grey.shade300,
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: currentImage != null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.check_circle, color: Colors.green, size: 64),
                              const SizedBox(height: 12),
                              Text(
                                'Đã chụp: ${currentStep['title']}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                currentImage,
                                style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                              ),
                            ],
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                slot == 'SELFIE' ? Icons.face : Icons.camera_alt_outlined,
                                size: 72,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Chưa có ảnh',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 15),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Action buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: ekycState.isLoading
                          ? null
                          : () async {
                              await ref.read(ekycProvider.notifier).uploadSlot(
                                    slot: slot,
                                    simulatedPath: '/uploads/ekyc/${slot.toLowerCase()}_sample.jpg',
                                  );
                              if (_currentStepIndex < 2) {
                                setState(() {
                                  _currentStepIndex++;
                                });
                              }
                            },
                      icon: const Icon(Icons.camera),
                      label: Text(currentImage == null ? 'Chụp ảnh' : 'Chụp lại'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  if (_currentStepIndex > 0) ...[
                    const SizedBox(width: 12),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _currentStepIndex--;
                        });
                      },
                      icon: const Icon(Icons.arrow_back),
                    ),
                  ],
                  if (_currentStepIndex < 2) ...[
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        setState(() {
                          _currentStepIndex++;
                        });
                      },
                      icon: const Icon(Icons.arrow_forward),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),

              if (ekycState.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Text(
                    ekycState.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.red, fontSize: 13),
                  ),
                ),

              // Submit button
              ElevatedButton(
                onPressed: (!ekycState.readyToSubmit || ekycState.isLoading)
                    ? null
                    : () async {
                        try {
                          final profile = await ref.read(ekycProvider.notifier).submit();
                          if (context.mounted) {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => EkycResultScreen(profile: profile),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            final profile = ref.read(ekycProvider).verifiedProfile;
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => EkycResultScreen(
                                  profile: profile,
                                  errorText: e.toString(),
                                ),
                              ),
                            );
                          }
                        }
                      },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: ekycState.isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'Gửi hồ sơ định danh',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
