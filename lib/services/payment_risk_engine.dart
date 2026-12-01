import '../models/dashboard_models.dart';
import '../models/risk_analysis_result.dart';
import '../models/risk_signal.dart';

/// Centralized, configurable risk score thresholds.
class RiskThresholds {
  const RiskThresholds({
    this.lowMax = 29,
    this.mediumMax = 59,
    this.highMax = 84,
    this.criticalMin = 85,
    this.trustedContactAlertMinScore = 85,
  });

  final int lowMax;
  final int mediumMax;
  final int highMax;
  final int criticalMin;
  final int trustedContactAlertMinScore;

  RiskLevel classify(int score) {
    if (score >= criticalMin) return RiskLevel.critical;
    if (score > mediumMax) return RiskLevel.high;
    if (score > lowMax) return RiskLevel.medium;
    return RiskLevel.low;
  }
}

/// Input payload for pre-payment risk evaluation.
class PaymentRiskRequest {
  const PaymentRiskRequest({
    required this.recipient,
    required this.amount,
    required this.note,
    this.isQrPayment = false,
    this.qrMetadata,
    this.userReportedScamContext = false,
    this.userReportedRemoteAccess = false,
    this.now,
  });

  final String recipient;
  final int amount;
  final String note;
  final bool isQrPayment;
  final QrPaymentMetadata? qrMetadata;
  final bool userReportedScamContext;
  final bool userReportedRemoteAccess;
  final DateTime? now;
}

/// Deterministic, rule-based Pre-Payment Risk Analysis Engine.
class PaymentRiskEngine {
  const PaymentRiskEngine({
    this.thresholds = const RiskThresholds(),
  });

  final RiskThresholds thresholds;

  RiskAnalysisResult evaluate({
    required PaymentRiskRequest request,
    required List<PaymentTransaction> history,
    required List<TrustedContact> trustedContacts,
  }) {
    final analyzedAt = request.now ?? DateTime.now();
    final signals = <RiskSignal>[];
    final checks = <RiskParameterCheck>[];

    // 1. Recipient Familiarity & Verification
    final recipientCheck = _analyzeRecipient(
      request: request,
      history: history,
      trustedContacts: trustedContacts,
      signals: signals,
    );
    checks.add(recipientCheck);

    // 2. Transaction Amount & 3. Behavior Pattern (Deviation, Velocity, Timing)
    final amountCheck = _analyzeAmount(
      request: request,
      signals: signals,
    );
    checks.add(amountCheck);

    final behaviorCheck = _analyzeBehaviorPattern(
      request: request,
      history: history,
      analyzedAt: analyzedAt,
      signals: signals,
    );
    checks.add(behaviorCheck);

    // 4. Scam Context
    final scamCheck = _analyzeScamContext(
      request: request,
      signals: signals,
    );
    checks.add(scamCheck);

    // 5 & 6. QR Authenticity & Location Verification (QR payments only)
    String? qrSummary;
    if (request.isQrPayment) {
      final qrChecks = _analyzeQrFraud(
        request: request,
        signals: signals,
      );
      checks.addAll(qrChecks.checks);
      qrSummary = qrChecks.summary;
    }

    // 7. Remote Access Signals
    final remoteCheck = _analyzeRemoteAccess(
      request: request,
      signals: signals,
    );
    checks.add(remoteCheck);

    // Normalize & cap score (0-100), avoiding excessive double-counting.
    final rawScore = _computeNormalizedScore(signals);
    final level = thresholds.classify(rawScore);

    final explanations = signals.isEmpty
        ? <String>[
            'No major suspicious indicators were identified for this payment.',
          ]
        : signals.map((s) => s.explanation).toList(growable: false);

    final recommendedAction = _recommendedActionFor(level);

    final shouldAlertTrusted =
        rawScore >= thresholds.trustedContactAlertMinScore &&
            trustedContacts.isNotEmpty;

    final trustedContactAlert = TrustedContactAlertResult(
      triggered: shouldAlertTrusted,
      statusLabel: shouldAlertTrusted
          ? 'Simulated'
          : (trustedContacts.isEmpty ? 'Unavailable' : 'Not Triggered'),
      notifiedContacts: shouldAlertTrusted
          ? trustedContacts.map((c) => c.name).toList(growable: false)
          : const <String>[],
      message: shouldAlertTrusted
          ? 'Prototype mode: Simulated Trusted Contact Alert for ₹${request.amount} to ${request.recipient}.'
          : (trustedContacts.isEmpty
              ? 'No trusted contacts configured.'
              : 'Risk score below Trusted Contact Alert threshold.'),
    );

    final safetyHold = SafetyHoldRecord(
      isHeld: level == RiskLevel.critical,
      reason: level == RiskLevel.critical
          ? 'Critical risk score ($rawScore/100) triggered automatic Safety Hold.'
          : 'Not on hold.',
      heldAt: level == RiskLevel.critical ? analyzedAt : null,
      faceVerificationAvailable: false,
      faceVerificationStatus: 'Face scanner unavailable on this build',
    );

    return RiskAnalysisResult(
      score: rawScore,
      level: level,
      signals: List.unmodifiable(signals),
      parameterChecks: List.unmodifiable(checks),
      explanations: List.unmodifiable(explanations),
      recommendedAction: recommendedAction,
      analyzedAt: analyzedAt,
      isQrPayment: request.isQrPayment,
      qrVerificationSummary: qrSummary,
      trustedContactAlert: trustedContactAlert,
      safetyHold: safetyHold,
    );
  }

  RiskParameterCheck _analyzeRecipient({
    required PaymentRiskRequest request,
    required List<PaymentTransaction> history,
    required List<TrustedContact> trustedContacts,
    required List<RiskSignal> signals,
  }) {
    final normalizedRecipient = request.recipient.trim().toLowerCase();
    final isTrusted = trustedContacts.any(
      (c) =>
          c.name.trim().toLowerCase() == normalizedRecipient ||
          c.phone.trim().toLowerCase() == normalizedRecipient,
    );

    final priorToRecipient = history.where(
      (t) =>
          t.status != TransactionRiskStatus.cancelled &&
          t.recipient.trim().toLowerCase() == normalizedRecipient,
    );

    final isKnownRecipient = isTrusted || priorToRecipient.isNotEmpty;

    if (!isKnownRecipient) {
      signals.add(
        const RiskSignal(
          id: 'new_recipient',
          category: 'Recipient',
          title: 'New Recipient',
          explanation: 'New recipient with no previous transactions.',
          weight: 15,
        ),
      );
    }

    if (!isTrusted) {
      signals.add(
        const RiskSignal(
          id: 'recipient_unverified',
          category: 'Recipient',
          title: 'Recipient Verification Unavailable',
          explanation: 'Recipient verification data unavailable.',
          weight: 10,
        ),
      );
    }

    if (isTrusted) {
      return const RiskParameterCheck(
        id: 'recipient_history',
        label: 'Recipient & History',
        status: RiskCheckStatus.passed,
        detail: 'Recipient is in your Trusted Contacts.',
      );
    }

    return RiskParameterCheck(
      id: 'recipient_history',
      label: 'Recipient & History',
      status: isKnownRecipient
          ? RiskCheckStatus.passed
          : RiskCheckStatus.warning,
      detail: isKnownRecipient
          ? 'Previous payment history found. Recipient verification data unavailable.'
          : 'New recipient. Recipient verification data unavailable.',
    );
  }

  RiskParameterCheck _analyzeAmount({
    required PaymentRiskRequest request,
    required List<RiskSignal> signals,
  }) {
    final amount = request.amount;
    if (amount >= 25000) {
      signals.add(
        RiskSignal(
          id: 'high_amount',
          category: 'Amount',
          title: 'High-Value Transaction',
          explanation:
              'High transfer amount (₹$amount) requires extra verification.',
          weight: 15,
        ),
      );
      return RiskParameterCheck(
        id: 'transaction_amount',
        label: 'Transaction Amount',
        status: RiskCheckStatus.warning,
        detail: 'High-value transfer (₹$amount).',
      );
    }

    if (amount >= 10000) {
      signals.add(
        RiskSignal(
          id: 'elevated_amount',
          category: 'Amount',
          title: 'Elevated Transaction Amount',
          explanation: 'Elevated transfer amount (₹$amount) noted.',
          weight: 8,
        ),
      );
      return RiskParameterCheck(
        id: 'transaction_amount',
        label: 'Transaction Amount',
        status: RiskCheckStatus.warning,
        detail: 'Elevated amount (₹$amount).',
      );
    }

    return RiskParameterCheck(
      id: 'transaction_amount',
      label: 'Transaction Amount',
      status: RiskCheckStatus.passed,
      detail: 'Amount ₹$amount is within normal single-transfer limits.',
    );
  }

  RiskParameterCheck _analyzeBehaviorPattern({
    required PaymentRiskRequest request,
    required List<PaymentTransaction> history,
    required DateTime analyzedAt,
    required List<RiskSignal> signals,
  }) {
    final validHistory = history
        .where((t) => t.status != TransactionRiskStatus.cancelled)
        .toList(growable: false);

    final notes = <String>[];
    var hasWarning = false;

    // Amount deviation from normal spending
    if (validHistory.length < 2) {
      notes.add('Insufficient transaction history for behavioral comparison.');
    } else {
      final total = validHistory.fold<int>(0, (sum, t) => sum + t.amount);
      final avg = total / validHistory.length;
      if (avg > 0 && request.amount >= avg * 3 && request.amount >= 5000) {
        hasWarning = true;
        signals.add(
          const RiskSignal(
            id: 'amount_deviation',
            category: 'Behavior',
            title: 'Unusual Spending Deviation',
            explanation:
                'Transaction amount is significantly higher than your normal spending pattern.',
            weight: 20,
          ),
        );
        notes.add(
          'Amount is significantly higher than your normal spending pattern.',
        );
      }
    }

    // Transaction velocity (recent 10 minutes)
    final recentTenMin = validHistory.where((t) {
      final ts = t.timestamp;
      if (ts == null) return false;
      final diff = analyzedAt.difference(ts);
      return diff.inMinutes >= 0 && diff.inMinutes <= 10;
    }).length;

    if (recentTenMin >= 3) {
      hasWarning = true;
      signals.add(
        RiskSignal(
          id: 'high_velocity',
          category: 'Velocity',
          title: 'High Transaction Velocity',
          explanation:
              'Multiple transactions ($recentTenMin) were detected in a short period.',
          weight: 15,
        ),
      );
      notes.add('$recentTenMin recent transactions in the last 10 minutes.');
    }

    // Unusual timing (00:00 - 05:00)
    if (analyzedAt.hour >= 0 && analyzedAt.hour < 5) {
      signals.add(
        const RiskSignal(
          id: 'unusual_timing',
          category: 'Timing',
          title: 'Unusual Transaction Hour',
          explanation:
              'Transaction initiated during late-night hours (timing analysis limited without full baseline).',
          weight: 5,
        ),
      );
      notes.add('Late-night hour; timing analysis is limited.');
    }

    return RiskParameterCheck(
      id: 'behavior_pattern',
      label: 'Behavior Pattern',
      status: hasWarning
          ? RiskCheckStatus.warning
          : (validHistory.length < 2
              ? RiskCheckStatus.unavailable
              : RiskCheckStatus.passed),
      detail: notes.isEmpty
          ? 'Consistent with your recent transaction pattern.'
          : notes.join(' '),
    );
  }

  RiskParameterCheck _analyzeScamContext({
    required PaymentRiskRequest request,
    required List<RiskSignal> signals,
  }) {
    final text = request.note.trim().toLowerCase();
    if (text.isEmpty && !request.userReportedScamContext) {
      return const RiskParameterCheck(
        id: 'scam_context',
        label: 'Scam Context',
        status: RiskCheckStatus.passed,
        detail: 'No scam context provided.',
      );
    }

    const urgencyKeywords = [
      'urgent',
      'immediately',
      'now',
      'kyc',
      'verify',
      'refund',
      'lottery',
      'prize',
    ];
    const threatKeywords = [
      'arrest',
      'police',
      'block',
      'blocked',
      'suspend',
      'suspended',
      'legal',
      'court',
      'freeze',
    ];
    const secrecyKeywords = [
      'do not tell',
      'secret',
      'confidential',
      'nobody',
      'dont tell',
    ];

    var detected = false;

    if (urgencyKeywords.any(text.contains) || request.userReportedScamContext) {
      detected = true;
      signals.add(
        const RiskSignal(
          id: 'urgency_pressure',
          category: 'Scam Context',
          title: 'Urgency Pressure Detected',
          explanation: 'Urgent payment pressure was reported.',
          weight: 15,
        ),
      );
    }

    if (threatKeywords.any(text.contains)) {
      detected = true;
      signals.add(
        const RiskSignal(
          id: 'threat_impersonation',
          category: 'Scam Context',
          title: 'Threat or Authority Impersonation',
          explanation:
              'Threatening or authority-impersonation language detected in payment note.',
          weight: 25,
        ),
      );
    }

    if (secrecyKeywords.any(text.contains)) {
      detected = true;
      signals.add(
        const RiskSignal(
          id: 'secrecy_manipulation',
          category: 'Scam Context',
          title: 'Secrecy / Manipulation',
          explanation: 'Secrecy or manipulation phrasing detected.',
          weight: 20,
        ),
      );
    }

    return RiskParameterCheck(
      id: 'scam_context',
      label: 'Scam Context',
      status: detected ? RiskCheckStatus.warning : RiskCheckStatus.passed,
      detail: detected
          ? 'Social-engineering or pressure indicators found in payment context.'
          : 'No scam indicators found in payment note.',
    );
  }

  _QrAnalysisBundle _analyzeQrFraud({
    required PaymentRiskRequest request,
    required List<RiskSignal> signals,
  }) {
    final qr = request.qrMetadata;
    final checks = <RiskParameterCheck>[];

    if (qr == null) {
      checks.add(
        const RiskParameterCheck(
          id: 'qr_authenticity',
          label: 'QR Authenticity',
          status: RiskCheckStatus.unavailable,
          detail: 'QR metadata unavailable.',
          qrOnly: true,
        ),
      );
      checks.add(
        const RiskParameterCheck(
          id: 'location_verification',
          label: 'Location Verification',
          status: RiskCheckStatus.unavailable,
          detail: 'GPS location verification unavailable on this device.',
          qrOnly: true,
        ),
      );
      return _QrAnalysisBundle(
        checks: checks,
        summary: 'QR metadata unavailable.',
      );
    }

    var qrWarning = false;
    final summaryParts = <String>[];

    if (qr.isSigned && !qr.isSignatureValid) {
      qrWarning = true;
      signals.add(
        const RiskSignal(
          id: 'invalid_qr_signature',
          category: 'QR Fraud',
          title: 'Invalid QR Signature',
          explanation: 'QR signature is invalid or payload may be altered.',
          weight: 25,
        ),
      );
      summaryParts.add('Invalid QR signature');
    } else if (!qr.isSigned &&
        qr.registeredMerchantUpiId != null &&
        qr.registeredMerchantUpiId!.isNotEmpty) {
      qrWarning = true;
      signals.add(
        const RiskSignal(
          id: 'unsigned_merchant_qr',
          category: 'QR Fraud',
          title: 'Unsigned Personal QR at Merchant',
          explanation:
              'Unsigned personal QR detected at a registered merchant location.',
          weight: 20,
        ),
      );
      summaryParts.add('Unsigned QR at merchant');
    } else {
      summaryParts.add(
        qr.isSigned ? 'Signed QR verified' : 'Standard RewindPay QR',
      );
    }

    if (qr.registeredMerchantUpiId != null &&
        qr.registeredMerchantUpiId!.isNotEmpty &&
        qr.registeredMerchantUpiId!.trim().toLowerCase() !=
            qr.upiId.trim().toLowerCase()) {
      qrWarning = true;
      signals.add(
        const RiskSignal(
          id: 'qr_sticker_swap',
          category: 'QR Fraud',
          title: 'QR Sticker-Swap Detected',
          explanation:
              'QR Sticker-Swap Detected: scanned UPI ID differs from registered merchant.',
          weight: 35,
        ),
      );
      summaryParts.add('QR Sticker-Swap Detected');
    }

    checks.add(
      RiskParameterCheck(
        id: 'qr_authenticity',
        label: 'QR Authenticity',
        status: qrWarning ? RiskCheckStatus.warning : RiskCheckStatus.passed,
        detail: summaryParts.join(' • '),
        qrOnly: true,
      ),
    );

    if (!qr.gpsAvailable) {
      checks.add(
        const RiskParameterCheck(
          id: 'location_verification',
          label: 'Location Verification',
          status: RiskCheckStatus.unavailable,
          detail: 'GPS location verification unavailable on this device.',
          qrOnly: true,
        ),
      );
    } else if (!qr.gpsMatchesMerchant) {
      signals.add(
        const RiskSignal(
          id: 'gps_merchant_mismatch',
          category: 'QR Fraud',
          title: 'Merchant Location Mismatch',
          explanation:
              'Current GPS location does not match registered merchant GeoTag.',
          weight: 35,
        ),
      );
      checks.add(
        const RiskParameterCheck(
          id: 'location_verification',
          label: 'Location Verification',
          status: RiskCheckStatus.warning,
          detail: 'Location mismatch with registered merchant.',
          qrOnly: true,
        ),
      );
    } else {
      checks.add(
        const RiskParameterCheck(
          id: 'location_verification',
          label: 'Location Verification',
          status: RiskCheckStatus.passed,
          detail: 'Location matches registered merchant.',
          qrOnly: true,
        ),
      );
    }

    return _QrAnalysisBundle(
      checks: checks,
      summary: summaryParts.join(' • '),
    );
  }

  RiskParameterCheck _analyzeRemoteAccess({
    required PaymentRiskRequest request,
    required List<RiskSignal> signals,
  }) {
    if (request.userReportedRemoteAccess) {
      signals.add(
        const RiskSignal(
          id: 'remote_access_reported',
          category: 'Remote Access',
          title: 'Remote Access Reported',
          explanation:
              'User reported active screen-sharing or remote-access assistance.',
          weight: 20,
        ),
      );
      return const RiskParameterCheck(
        id: 'remote_access',
        label: 'Remote Access Signals',
        status: RiskCheckStatus.warning,
        detail: 'User reported active screen-sharing or remote access.',
      );
    }

    return const RiskParameterCheck(
      id: 'remote_access',
      label: 'Remote Access Signals',
      status: RiskCheckStatus.unavailable,
      detail: 'Remote access detection unavailable on this device.',
    );
  }

  int _computeNormalizedScore(List<RiskSignal> signals) {
    if (signals.isEmpty) return 0;
    var total = 0;
    var scamCategoryTotal = 0;

    for (final s in signals) {
      if (s.category == 'Scam Context') {
        scamCategoryTotal += s.weight;
      } else {
        total += s.weight;
      }
    }

    // Cap correlated scam-context signals at 45 to avoid excessive double-counting.
    if (scamCategoryTotal > 45) {
      scamCategoryTotal = 45;
    }
    total += scamCategoryTotal;

    if (total < 0) return 0;
    if (total > 100) return 100;
    return total;
  }

  String _recommendedActionFor(RiskLevel level) {
    switch (level) {
      case RiskLevel.low:
        return 'Allow payment after standard user confirmation.';
      case RiskLevel.medium:
        return 'Warn user and require additional confirmation before proceeding.';
      case RiskLevel.high:
        return 'Pause payment and require recipient review before proceeding.';
      case RiskLevel.critical:
        return 'Place payment on Safety Hold and trigger Trusted Contact Alert.';
    }
  }
}

class _QrAnalysisBundle {
  const _QrAnalysisBundle({
    required this.checks,
    required this.summary,
  });

  final List<RiskParameterCheck> checks;
  final String summary;
}
