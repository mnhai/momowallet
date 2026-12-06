import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class MobileDeviceFrame extends StatelessWidget {
  final Widget child;

  const MobileDeviceFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return child;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Trên màn hình điện thoại thực tế, render trực tiếp full màn hình
        if (constraints.maxWidth <= 500) {
          return child;
        }

        // Trên màn hình Web / Desktop máy tính: bọc trong khung điện thoại chuẩn mockup DESIGN.md
        return Material(
          color: AppTheme.surface0,
          child: Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 24),
              width: 390,
              height: 820,
              decoration: BoxDecoration(
                color: AppTheme.surface2,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppTheme.borderStrong,
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 30,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(23),
                child: Column(
                  children: [
                    // Status bar: 9:41 + icons chuẩn DESIGN.md (sb)
                    Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      color: AppTheme.surface2,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '9:41',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          Row(
                            children: [
                              Icon(Icons.signal_cellular_alt, size: 13, color: AppTheme.textSecondary),
                              SizedBox(width: 4),
                              Icon(Icons.wifi, size: 13, color: AppTheme.textSecondary),
                              SizedBox(width: 4),
                              Icon(Icons.battery_full, size: 14, color: AppTheme.textSecondary),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Màn hình ứng dụng — bọc ScaffoldMessenger bên trong khung 390px để SnackBar/Toast không tràn màn hình Chrome
                    Expanded(
                      child: ScaffoldMessenger(
                        child: child,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
