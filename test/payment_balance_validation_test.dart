import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rewindpay/screens/payment_screen.dart';
import 'package:rewindpay/services/dashboard_repository.dart';

void main() {
  setUp(() {
    MockDashboardRepository.instance.reset();
  });

  testWidgets('Rejects payment when RewindPay balance is ₹0', (tester) async {
    final repo = MockDashboardRepository.instance;
    expect(repo.profile.value.sandboxBalance, 0.0);
    expect(repo.transactions.value, isEmpty);

    await tester.pumpWidget(
      MaterialApp(
        home: PaymentScreen(repository: repo),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'Meera Nair');
    await tester.enterText(find.byType(TextFormField).at(1), '500');
    await tester.enterText(find.byType(TextFormField).at(2), 'Coffee');

    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(
      find.text(
        'Insufficient RewindPay balance. Your payment could not be completed.',
      ),
      findsOneWidget,
    );
    expect(repo.transactions.value, isEmpty);
  });
}
