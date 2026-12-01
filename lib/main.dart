import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:rewindpay/core/services/supabase_service.dart';
import 'package:rewindpay/theme/app_theme.dart';
import 'package:rewindpay/screens/login_signup_screen.dart';
import 'package:rewindpay/screens/home_dashboard.dart';
import 'package:rewindpay/screens/payment_screen.dart';
import 'package:rewindpay/screens/trusted_contacts_screen.dart';
import 'package:rewindpay/screens/transaction_history_screen.dart';
import 'package:rewindpay/screens/notifications_screen.dart';
import 'package:rewindpay/screens/check_balance_screen.dart';
import 'package:rewindpay/screens/qr_scanner_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('[STARTUP] Binding initialized');
  try {
    await dotenv.load(fileName: '.env');
    debugPrint('[STARTUP] Environment loaded');
  } catch (e, st) {
    debugPrint('[STARTUP] Environment load failed: $e\n$st');
  }
  unawaited(SupabaseService.instance.initialize());
  debugPrint('[STARTUP] runApp called');
  runApp(const RewindPayApp());
}

class RewindPayApp extends StatelessWidget {
  const RewindPayApp({super.key});

  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case '/get-started':
        final isLogin =
            settings.arguments is bool ? settings.arguments as bool : true;
        return MaterialPageRoute(
          builder: (context) => LoginSignupScreen(initialIsLoginMode: isLogin),
        );

      case '/home':
        final userLabel = settings.arguments is String
            ? settings.arguments as String
            : null;

        return MaterialPageRoute(
          builder: (context) => HomeDashboard(userLabel: userLabel),
        );

      case '/payment':
        return MaterialPageRoute(builder: (context) => PaymentScreen());

      case '/scan':
        return MaterialPageRoute(builder: (context) => QrScannerScreen());

      case '/trusted-contacts':
        return MaterialPageRoute(builder: (context) => TrustedContactsScreen());

      case '/history':
        return MaterialPageRoute(
          builder: (context) => TransactionHistoryScreen(),
        );

      case '/notifications':
        return MaterialPageRoute(builder: (context) => NotificationsScreen());

      case '/check-balance':
        return MaterialPageRoute(builder: (context) => CheckBalanceScreen());

      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('[STARTUP] Initial screen loaded');
    return MaterialApp(
      title: 'RewindPay',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: HomeDashboard(),
      onGenerateRoute: onGenerateRoute,
    );
  }
}
