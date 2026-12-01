import 'package:flutter_test/flutter_test.dart';
import 'package:rewindpay/models/dashboard_models.dart';
import 'package:rewindpay/models/risk_analysis_result.dart';
import 'package:rewindpay/models/risk_signal.dart';
import 'package:rewindpay/services/payment_risk_engine.dart';

void main() {
  const engine = PaymentRiskEngine();
  final fixedNow = DateTime(2026, 12, 1, 14, 30);

  const trustedContacts = [
    TrustedContact(
      id: 'tc-1',
      name: 'Meera Nair',
      phone: '+91 98450 11223',
      relationship: 'Sister',
    ),
  ];

  final sampleHistory = [
    PaymentTransaction(
      id: 'tx-1',
      recipient: 'Meera Nair',
      upiId: 'meera@okicici',
      amountInr: 1200,
      dateLabel: 'Yesterday',
      purpose: 'Dinner split',
      status: TransactionRiskStatus.safe,
      timestamp: fixedNow.subtract(const Duration(days: 1)),
    ),
    PaymentTransaction(
      id: 'tx-2',
      recipient: 'Local Bakery',
      upiId: 'bakery@upi',
      amountInr: 800,
      dateLabel: '2 days ago',
      purpose: 'Snacks',
      status: TransactionRiskStatus.safe,
      timestamp: fixedNow.subtract(const Duration(days: 2)),
    ),
  ];

  test('Low-risk payment to trusted recipient', () {
    final result = engine.evaluate(
      request: PaymentRiskRequest(
        recipient: 'Meera Nair',
        amount: 500,
        note: 'Coffee & Snacks',
        now: fixedNow,
      ),
      history: sampleHistory,
      trustedContacts: trustedContacts,
    );

    expect(result.score, lessThanOrEqualTo(29));
    expect(result.level, RiskLevel.low);
    expect(result.safetyHold.isHeld, isFalse);
    expect(result.trustedContactAlert.triggered, isFalse);
  });

  test('New recipient and unverified data produces medium/low-borderline score', () {
    final result = engine.evaluate(
      request: PaymentRiskRequest(
        recipient: 'unknown.vendor@upi',
        amount: 12000,
        note: 'Order payment',
        now: fixedNow,
      ),
      history: sampleHistory,
      trustedContacts: trustedContacts,
    );

    expect(result.score, inInclusiveRange(30, 59));
    expect(result.level, RiskLevel.medium);
    expect(
      result.explanations,
      contains('Recipient verification data unavailable.'),
    );
  });

  test('Insufficient transaction history is explicitly reported', () {
    final result = engine.evaluate(
      request: PaymentRiskRequest(
        recipient: 'Meera Nair',
        amount: 1500,
        note: 'Lunch',
        now: fixedNow,
      ),
      history: const [],
      trustedContacts: trustedContacts,
    );

    final behaviorCheck = result.parameterChecks
        .firstWhere((c) => c.id == 'behavior_pattern');
    expect(
      behaviorCheck.detail,
      contains('Insufficient transaction history for behavioral comparison.'),
    );
  });

  test('High-risk payment with urgency, threat, and high amount', () {
    final result = engine.evaluate(
      request: PaymentRiskRequest(
        recipient: 'scamalert@upi',
        amount: 25000,
        note: 'Urgent KYC verify or account will be blocked',
        now: fixedNow,
      ),
      history: sampleHistory,
      trustedContacts: trustedContacts,
    );

    expect(result.score, greaterThanOrEqualTo(85));
    expect(result.level, RiskLevel.critical);
    expect(result.safetyHold.isHeld, isTrue);
    expect(result.trustedContactAlert.triggered, isTrue);
    expect(result.trustedContactAlert.statusLabel, 'Simulated');
    expect(result.safetyHold.faceVerificationAvailable, isFalse);
  });

  test('Repeated transactions trigger high velocity signal', () {
    final rapidHistory = List.generate(
      4,
      (i) => PaymentTransaction(
        id: 'rapid-$i',
        recipient: 'Friend $i',
        upiId: 'friend$i@upi',
        amountInr: 500,
        dateLabel: 'Just now',
        purpose: 'Test',
        status: TransactionRiskStatus.safe,
        timestamp: fixedNow.subtract(Duration(minutes: i + 1)),
      ),
    );

    final result = engine.evaluate(
      request: PaymentRiskRequest(
        recipient: 'Meera Nair',
        amount: 500,
        note: 'Transfer',
        now: fixedNow,
      ),
      history: rapidHistory,
      trustedContacts: trustedContacts,
    );

    expect(result.signals.any((s) => s.id == 'high_velocity'), isTrue);
  });

  test('QR signature mismatch and sticker-swap detection', () {
    final result = engine.evaluate(
      request: PaymentRiskRequest(
        recipient: 'fake@upi',
        amount: 1500,
        note: 'QR Scan Payment',
        isQrPayment: true,
        qrMetadata: const QrPaymentMetadata(
          rawPayload: 'rewindpay://pay?pa=fake@upi',
          recipientName: 'Fake',
          upiId: 'fake@upi',
          isSigned: true,
          isSignatureValid: false,
          registeredMerchantUpiId: 'realmerchant@upi',
          gpsAvailable: false,
        ),
        now: fixedNow,
      ),
      history: sampleHistory,
      trustedContacts: trustedContacts,
    );

    expect(result.signals.any((s) => s.id == 'invalid_qr_signature'), isTrue);
    expect(result.signals.any((s) => s.id == 'qr_sticker_swap'), isTrue);
    final locCheck = result.parameterChecks
        .firstWhere((c) => c.id == 'location_verification');
    expect(locCheck.status, RiskCheckStatus.unavailable);
  });

  test('Remote access detection unavailable when not reported', () {
    final result = engine.evaluate(
      request: PaymentRiskRequest(
        recipient: 'Meera Nair',
        amount: 500,
        note: 'Coffee',
        now: fixedNow,
      ),
      history: sampleHistory,
      trustedContacts: trustedContacts,
    );

    final remoteCheck =
        result.parameterChecks.firstWhere((c) => c.id == 'remote_access');
    expect(remoteCheck.status, RiskCheckStatus.unavailable);
    expect(
      remoteCheck.detail,
      'Remote access detection unavailable on this device.',
    );
  });
}
