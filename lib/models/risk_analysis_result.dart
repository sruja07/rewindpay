import 'risk_signal.dart';

/// Optional QR metadata passed from Scan & Pay into the risk engine.
class QrPaymentMetadata {
  const QrPaymentMetadata({
    required this.rawPayload,
    required this.recipientName,
    required this.upiId,
    this.merchantCode,
    this.signature,
    this.isSigned = false,
    this.isSignatureValid = false,
    this.registeredMerchantName,
    this.registeredMerchantUpiId,
    this.gpsAvailable = false,
    this.gpsMatchesMerchant = false,
  });

  final String rawPayload;
  final String recipientName;
  final String upiId;
  final String? merchantCode;
  final String? signature;
  final bool isSigned;
  final bool isSignatureValid;
  final String? registeredMerchantName;
  final String? registeredMerchantUpiId;
  final bool gpsAvailable;
  final bool gpsMatchesMerchant;
}

/// Result of Trusted Contact Alert evaluation/simulation.
class TrustedContactAlertResult {
  const TrustedContactAlertResult({
    required this.triggered,
    required this.statusLabel,
    required this.notifiedContacts,
    required this.message,
  });

  final bool triggered;
  final String statusLabel;
  final List<String> notifiedContacts;
  final String message;
}

/// Safety Hold state for critical-risk transactions.
class SafetyHoldRecord {
  const SafetyHoldRecord({
    required this.isHeld,
    required this.reason,
    this.heldAt,
    this.faceVerificationAttempted = false,
    this.faceVerificationAvailable = false,
    this.faceVerificationStatus = 'Not attempted',
  });

  final bool isHeld;
  final String reason;
  final DateTime? heldAt;
  final bool faceVerificationAttempted;
  final bool faceVerificationAvailable;
  final String faceVerificationStatus;

  SafetyHoldRecord copyWith({
    bool? isHeld,
    String? reason,
    DateTime? heldAt,
    bool? faceVerificationAttempted,
    bool? faceVerificationAvailable,
    String? faceVerificationStatus,
  }) {
    return SafetyHoldRecord(
      isHeld: isHeld ?? this.isHeld,
      reason: reason ?? this.reason,
      heldAt: heldAt ?? this.heldAt,
      faceVerificationAttempted:
          faceVerificationAttempted ?? this.faceVerificationAttempted,
      faceVerificationAvailable:
          faceVerificationAvailable ?? this.faceVerificationAvailable,
      faceVerificationStatus:
          faceVerificationStatus ?? this.faceVerificationStatus,
    );
  }
}

/// Complete output of the RewindPay Pre-Payment Risk Analysis Engine.
class RiskAnalysisResult {
  const RiskAnalysisResult({
    required this.score,
    required this.level,
    required this.signals,
    required this.parameterChecks,
    required this.explanations,
    required this.recommendedAction,
    required this.analyzedAt,
    required this.isQrPayment,
    this.qrVerificationSummary,
    required this.trustedContactAlert,
    required this.safetyHold,
  });

  final int score;
  final RiskLevel level;
  final List<RiskSignal> signals;
  final List<RiskParameterCheck> parameterChecks;
  final List<String> explanations;
  final String recommendedAction;
  final DateTime analyzedAt;
  final bool isQrPayment;
  final String? qrVerificationSummary;
  final TrustedContactAlertResult trustedContactAlert;
  final SafetyHoldRecord safetyHold;

  RiskAnalysisResult copyWith({
    SafetyHoldRecord? safetyHold,
    TrustedContactAlertResult? trustedContactAlert,
  }) {
    return RiskAnalysisResult(
      score: score,
      level: level,
      signals: signals,
      parameterChecks: parameterChecks,
      explanations: explanations,
      recommendedAction: recommendedAction,
      analyzedAt: analyzedAt,
      isQrPayment: isQrPayment,
      qrVerificationSummary: qrVerificationSummary,
      trustedContactAlert: trustedContactAlert ?? this.trustedContactAlert,
      safetyHold: safetyHold ?? this.safetyHold,
    );
  }
}
