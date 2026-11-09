import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/bnpl/screens/bnpl_dashboard_screen.dart';
import 'features/bnpl/screens/bnpl_debts_screen.dart';
import 'features/bnpl/screens/bnpl_register_screen.dart';
import 'features/bnpl/screens/bnpl_repayment_screen.dart';
import 'features/groupfund/screens/create_group_fund_screen.dart';
import 'features/groupfund/screens/group_fund_dashboard_screen.dart';
import 'features/groupfund/screens/pending_invitations_screen.dart';
import 'features/notification/screens/notification_center_screen.dart';
import 'features/notification/widgets/notification_badge_icon.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/savings/open_term_deposit_screen.dart';
import 'screens/savings/savings_dashboard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    DevicePreview(
      enabled: kIsWeb,
      builder: (context) => const ProviderScope(
        child: EWalletApp(),
      ),
    ),
  );
}

class EWalletApp extends ConsumerWidget {
  const EWalletApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return MaterialApp(
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routes: {
        '/savings': (context) => const SavingsDashboardScreen(),
        '/savings/open': (context) => const OpenTermDepositScreen(),
        '/group-funds': (context) => const GroupFundDashboardScreen(),
        '/group-funds/create': (context) => const CreateGroupFundScreen(),
        '/group-funds/invitations': (context) => const PendingInvitationsScreen(),
        '/bnpl': (context) => const BnplDashboardScreen(),
        '/bnpl/register': (context) => const BnplRegisterScreen(),
        '/bnpl/debts': (context) => const BnplDebtsScreen(),
        '/bnpl/repayment': (context) => const BnplRepaymentScreen(),
        '/notifications': (context) => const NotificationCenterScreen(),
      },
      home: authState.status == AuthStatus.authenticated
          ? Scaffold(
              appBar: AppBar(
                title: Text(AppConfig.appName),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.credit_card_outlined),
                    tooltip: 'Ví trả sau',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const BnplDashboardScreen()),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.groups_outlined),
                    tooltip: 'Quỹ nhóm',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const GroupFundDashboardScreen()),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.savings_outlined),
                    tooltip: 'Tiết kiệm',
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const SavingsDashboardScreen()),
                    ),
                  ),
                  const NotificationBadgeIcon(),
                  IconButton(
                    icon: const Icon(Icons.logout),
                    onPressed: () => ref.read(authStateProvider.notifier).logout(),
                  ),
                ],
              ),
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle_outline, size: 64, color: Colors.green),
                    const SizedBox(height: 16),
                    Text(
                      'Xin chào, ${authState.user?.fullName ?? "Người dùng"}!',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Số điện thoại: ${authState.user?.phone ?? ""}',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const GroupFundDashboardScreen()),
                      ),
                      icon: const Icon(Icons.groups),
                      label: const Text('Quỹ Nhóm (Group Fund)'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(240, 48),
                        backgroundColor: Colors.blue[700],
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SavingsDashboardScreen()),
                      ),
                      icon: const Icon(Icons.savings),
                      label: const Text('Tiết kiệm & Ví Tài Lộc'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(240, 48),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BnplDashboardScreen()),
                      ),
                      icon: const Icon(Icons.credit_card),
                      label: const Text('Ví Trả Sau (BNPL)'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(240, 48),
                        backgroundColor: Colors.deepPurple[700],
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : const LoginScreen(),
    );
  }
}
