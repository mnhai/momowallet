import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/bnpl/screens/bnpl_dashboard_screen.dart';
import 'features/bnpl/screens/bnpl_debts_screen.dart';
import 'features/bnpl/screens/bnpl_register_screen.dart';
import 'features/bnpl/screens/bnpl_repayment_screen.dart';
import 'features/expense/screens/spending_limits_screen.dart';
import 'features/expense/screens/spending_stats_screen.dart';
import 'features/groupfund/screens/create_group_fund_screen.dart';
import 'features/groupfund/screens/group_fund_dashboard_screen.dart';
import 'features/groupfund/screens/pending_invitations_screen.dart';
import 'features/notification/screens/notification_center_screen.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/bank/bank_links_screen.dart';
import 'screens/bank/link_bank_screen.dart';
import 'screens/ekyc/ekyc_intro_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/account_info_screen.dart';
import 'screens/savings/open_term_deposit_screen.dart';
import 'screens/savings/savings_dashboard_screen.dart';
import 'screens/savings/withdraw_savings_screen.dart';
import 'screens/transaction/topup_screen.dart';
import 'screens/transaction/transfer_result_screen.dart';
import 'screens/transaction/transfer_screen.dart';
import 'screens/transaction/withdraw_screen.dart';
import 'widgets/mobile_device_frame.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    SemanticsBinding.instance.ensureSemantics();
  }
  runApp(
    const ProviderScope(
      child: EWalletApp(),
    ),
  );
}

class EWalletApp extends ConsumerWidget {
  const EWalletApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return MaterialApp(
      builder: (context, child) => MobileDeviceFrame(child: child ?? const SizedBox.shrink()),
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routes: {
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/home': (context) => const HomeScreen(),
        '/topup': (context) => const TopupScreen(),
        '/withdraw': (context) => const WithdrawScreen(),
        '/transfer': (context) => const TransferScreen(),
        '/transfer/result': (context) => const TransferResultScreen(),
        '/banks': (context) => const BankLinksScreen(),
        '/link-bank': (context) => const LinkBankScreen(),
        '/savings': (context) => const SavingsDashboardScreen(),
        '/savings/open': (context) => const OpenTermDepositScreen(),
        '/savings/withdraw': (context) => const WithdrawSavingsScreen(),
        '/group-funds': (context) => const GroupFundDashboardScreen(),
        '/group-funds/create': (context) => const CreateGroupFundScreen(),
        '/group-funds/invitations': (context) => const PendingInvitationsScreen(),
        '/bnpl': (context) => const BnplDashboardScreen(),
        '/bnpl/register': (context) => const BnplRegisterScreen(),
        '/bnpl/debts': (context) => const BnplDebtsScreen(),
        '/bnpl/repayment': (context) => const BnplRepaymentScreen(),
        '/expense/stats': (context) => const SpendingStatsScreen(),
        '/expense/limits': (context) => const SpendingLimitsScreen(),
        '/notifications': (context) => const NotificationCenterScreen(),
        '/ekyc': (context) => const EkycIntroScreen(),
        '/account-info': (context) => const AccountInfoScreen(),
      },
      home: authState.status == AuthStatus.authenticated
          ? const HomeScreen()
          : const LoginScreen(),
    );
  }
}
