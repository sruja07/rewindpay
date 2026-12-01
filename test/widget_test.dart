import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rewindpay/main.dart';
import 'package:rewindpay/screens/check_balance_screen.dart';
import 'package:rewindpay/screens/home_dashboard.dart';
import 'package:rewindpay/screens/login_signup_screen.dart';
import 'package:rewindpay/screens/notifications_screen.dart';
import 'package:rewindpay/screens/payment_screen.dart';
import 'package:rewindpay/screens/transaction_history_screen.dart';
import 'package:rewindpay/screens/trusted_contacts_screen.dart';
import 'package:rewindpay/screens/welcome_screen.dart';
import 'package:rewindpay/services/auth_service.dart';
import 'package:rewindpay/services/dashboard_repository.dart';
import 'package:rewindpay/widgets/gradient_button.dart';

void _setPhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  setUp(() {
    AuthService.resetSession();
    MockDashboardRepository.instance.reset();
  });

  testWidgets('Welcome screen renders brand and CTA', (WidgetTester tester) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(const RewindPayApp());
    await tester.pump();

    expect(find.text('RewindPay'), findsOneWidget);
    expect(find.text('Get Started →'), findsOneWidget);
    expect(find.text('AI-powered payment safety'), findsOneWidget);
  });

  testWidgets('Get Started opens LoginSignupScreen and Back returns to Welcome',
      (WidgetTester tester) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(const RewindPayApp());
    await tester.pump();

    await tester.tap(find.text('Get Started →'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginSignupScreen), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(find.byType(LoginSignupScreen), findsNothing);
  });

  testWidgets('LoginSignupScreen renders in login mode and toggles password visibility',
      (WidgetTester tester) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: LoginSignupScreen(),
      ),
    );
    await tester.pump();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Email or mobile'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);
    expect(find.text('Create Account'), findsWidgets);
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pump();

    expect(find.byIcon(Icons.visibility), findsOneWidget);
  });

  testWidgets('Login shows validation errors for empty and invalid fields',
      (WidgetTester tester) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: LoginSignupScreen(),
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(GradientPrimaryButton).first);
    await tester.pumpAndSettle();

    expect(find.text('Email or mobile is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'invalid');
    await tester.enterText(find.byType(TextField).at(1), '1234');
    await tester.tap(find.byType(GradientPrimaryButton).first);
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email or mobile number'), findsOneWidget);
    expect(find.text('Password must be at least 8 characters'), findsOneWidget);
  });

  testWidgets('Toggle to signup mode shows signup fields',
      (WidgetTester tester) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: LoginSignupScreen(),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Create Account').first);
    await tester.pumpAndSettle();

    expect(find.text('Create account'), findsOneWidget);
    expect(find.text('Full name'), findsOneWidget);
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Email address'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);
    expect(find.text('Create Account'), findsWidgets);
  });

  testWidgets('Signup validates mismatched passwords and invalid email',
      (WidgetTester tester) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: LoginSignupScreen(),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Create Account').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Alex Rivera');
    await tester.enterText(find.byType(TextField).at(1), '+91 9876543210');
    await tester.enterText(find.byType(TextField).at(2), 'not-an-email');
    await tester.enterText(find.byType(TextField).at(3), 'short');
    await tester.enterText(find.byType(TextField).at(4), 'different');

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(GradientPrimaryButton).first);
    await tester.pump();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Password must be at least 8 characters'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('Forgot password dialog validates email and submits reset request',
      (WidgetTester tester) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(
      const MaterialApp(
        home: LoginSignupScreen(),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Forgot Password?'));
    await tester.pumpAndSettle();

    expect(find.text('Forgot Password'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'user@example.com');
    await tester.tap(find.text('Send reset link'));
    await tester.pumpAndSettle();

    expect(find.text('Reset link sent to user@example.com'), findsOneWidget);
  });

  testWidgets('Successful login navigates to Main Dashboard and Profile logout returns to auth',
      (WidgetTester tester) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(const RewindPayApp());
    await tester.pump();

    await tester.tap(find.text('Get Started →').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'lakshmi@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password123');

    await tester.tap(find.byType(GradientPrimaryButton).first);
    await tester.pumpAndSettle();

    expect(find.byType(LoginSignupScreen), findsNothing);
    expect(find.byType(HomeDashboard), findsOneWidget);
    expect(find.text('Hi, Lakshmi 👋'), findsOneWidget);
    expect(find.text('RewindPay Protection'), findsOneWidget);
    expect(find.text('Protection Active'), findsOneWidget);
    expect(find.text('Check a Payment'), findsOneWidget);
    expect(find.text('Coffee Shop'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('lakshmi@example.com'), findsOneWidget);

    await tester.ensureVisible(find.text('Logout'));
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();

    expect(find.byType(LoginSignupScreen), findsOneWidget);
  });

  testWidgets('Successful signup navigates to Main Dashboard with personalized greeting',
      (WidgetTester tester) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(const RewindPayApp());
    await tester.pump();

    await tester.tap(find.text('Get Started →').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Account').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Alex Rivera');
    await tester.enterText(find.byType(TextField).at(1), '+91 9876543210');
    await tester.enterText(find.byType(TextField).at(2), 'alex@example.com');
    await tester.enterText(find.byType(TextField).at(3), 'password123');
    await tester.enterText(find.byType(TextField).at(4), 'password123');

    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(GradientPrimaryButton).first);
    await tester.pumpAndSettle();

    expect(find.byType(HomeDashboard), findsOneWidget);
    expect(find.text('Hi, Alex 👋'), findsOneWidget);
  });

  testWidgets('Dashboard navigation opens Notifications, Payment, Trusted Contacts, History, and tabs',
      (WidgetTester tester) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeDashboard(),
        onGenerateRoute: RewindPayApp.onGenerateRoute,
      ),
    );
    await tester.pump();

    // 1. Notifications screen
    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.text('No safety alerts yet'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // 2. Payment screen via Send Money hero button
    await tester.ensureVisible(find.text('Send Money').first);
    await tester.tap(find.text('Send Money').first);
    await tester.pumpAndSettle();
    expect(find.byType(PaymentScreen), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'Tea Stall');
    await tester.enterText(find.byType(TextField).at(1), '85');
    await tester.enterText(find.byType(TextField).at(2), 'Evening tea');
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Sandbox Check Complete'), findsOneWidget);
    await tester.tap(find.text('Confirm Sandbox Payment'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeDashboard), findsOneWidget);
    expect(find.text('Tea Stall'), findsOneWidget);

    // 3. Trusted Contacts screen
    await tester.ensureVisible(find.text('Trusted Contacts'));
    await tester.tap(find.text('Trusted Contacts'));
    await tester.pumpAndSettle();
    expect(find.byType(TrustedContactsScreen), findsOneWidget);
    expect(find.text('Meera Nair'), findsOneWidget);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Priya Nair');
    await tester.enterText(find.byType(TextField).at(1), '+91 98111 22334');
    await tester.tap(find.text('Save Contact'));
    await tester.pumpAndSettle();
    expect(find.text('Priya Nair'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // 4. Transaction History via View All
    await tester.ensureVisible(find.text('View All'));
    await tester.tap(find.text('View All'));
    await tester.pumpAndSettle();
    expect(find.byType(TransactionHistoryScreen), findsOneWidget);
    expect(find.text('Unknown Recipient'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    // 5. Bottom navigation tabs: History & Safety
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(find.text('Sample sandbox transactions shown for safety review demos.'), findsOneWidget);

    await tester.tap(find.text('Safety'));
    await tester.pumpAndSettle();
    expect(find.text('Safety & Protection'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Scam Prevention Tips'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Scam Prevention Tips'), findsOneWidget);
  });

  testWidgets('Profile Check Balance verifies password, hides/reveals balance, and reflects sandbox payments',
      (WidgetTester tester) async {
    _setPhoneViewport(tester);

    await tester.pumpWidget(const RewindPayApp());
    await tester.pump();

    // Login with a user-specific password.
    await tester.tap(find.text('Get Started →').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'lakshmi@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret1234');
    await tester.tap(find.byType(GradientPrimaryButton).first);
    await tester.pumpAndSettle();

    // Ensure Check Balance is not on the Home tab (offstage Profile tab is ignored by find.text).
    expect(find.text('Check Balance'), findsNothing);

    // Navigate to Profile → Check Balance.
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check Balance'));
    await tester.tap(find.text('Check Balance'));
    await tester.pumpAndSettle();

    expect(find.byType(CheckBalanceScreen), findsOneWidget);
    expect(find.text('₹25,000.00'), findsNothing);

    // Empty password validation.
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(find.text('Password is required'), findsOneWidget);

    // Show/hide password toggle works.
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_off));
    await tester.pump();
    expect(find.byIcon(Icons.visibility), findsOneWidget);

    // Wrong password error keeps balance hidden.
    await tester.enterText(find.byType(TextField).first, 'wrongpass');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(find.text('Incorrect password. Please try again.'), findsOneWidget);
    expect(find.text('₹25,000.00'), findsNothing);

    // Correct password reveals virtual balance.
    await tester.enterText(find.byType(TextField).first, 'secret1234');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();
    expect(find.text('₹25,000.00'), findsOneWidget);
    expect(find.text('Virtual Balance'), findsOneWidget);
    expect(find.text('RewindPay Sandbox'), findsWidgets);

    // Hide Balance hides it again.
    await tester.ensureVisible(find.text('Hide Balance'));
    await tester.tap(find.text('Hide Balance'));
    await tester.pumpAndSettle();
    expect(find.text('₹25,000.00'), findsNothing);
    expect(find.text('Verify'), findsOneWidget);

    // Return to Dashboard, send ₹1,200 in sandbox, and verify balance updated.
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Send Money').first);
    await tester.tap(find.text('Send Money').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Rahul');
    await tester.enterText(find.byType(TextField).at(1), '1200');
    await tester.enterText(find.byType(TextField).at(2), 'Lunch split');
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Sandbox Payment'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Check Balance'));
    await tester.tap(find.text('Check Balance'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'secret1234');
    await tester.tap(find.text('Verify'));
    await tester.pumpAndSettle();

    expect(find.text('₹23,800.00'), findsOneWidget);
  });
}
