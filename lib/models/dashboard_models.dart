import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Risk classification for a sandbox or evaluated payment transaction.
enum TransactionRiskStatus {
  safe,
  reviewed,
  cancelled,
  protected;

  String get label {
    switch (this) {
      case TransactionRiskStatus.safe:
        return 'Safe';
      case TransactionRiskStatus.reviewed:
        return 'Reviewed';
      case TransactionRiskStatus.cancelled:
        return 'Cancelled';
      case TransactionRiskStatus.protected:
        return 'Protected';
    }
  }

  Color get foregroundColor {
    switch (this) {
      case TransactionRiskStatus.safe:
      case TransactionRiskStatus.protected:
        return AppColors.safeGreen;
      case TransactionRiskStatus.reviewed:
        return AppColors.warningAmber;
      case TransactionRiskStatus.cancelled:
        return AppColors.dangerRed;
    }
  }

  Color get backgroundColor {
    switch (this) {
      case TransactionRiskStatus.safe:
      case TransactionRiskStatus.protected:
        return AppColors.safeGreenBg;
      case TransactionRiskStatus.reviewed:
        return AppColors.warningAmberBg;
      case TransactionRiskStatus.cancelled:
        return AppColors.dangerRedBg;
    }
  }

  IconData get icon {
    switch (this) {
      case TransactionRiskStatus.safe:
        return Icons.check_circle_outline_rounded;
      case TransactionRiskStatus.protected:
        return Icons.verified_user_outlined;
      case TransactionRiskStatus.reviewed:
        return Icons.visibility_outlined;
      case TransactionRiskStatus.cancelled:
        return Icons.cancel_outlined;
    }
  }
}

/// Formats an INR amount with Indian digit grouping (e.g. ₹25,000 or ₹25,000.00).
String formatInrAmount(num amount, {bool showDecimals = false}) {
  final fixed = showDecimals
      ? amount.toStringAsFixed(2)
      : amount.round().toString();
  final parts = fixed.split('.');
  final intPart = parts[0];
  final formattedInt = _formatIndianGrouping(intPart);
  if (parts.length > 1) {
    return '₹$formattedInt.${parts[1]}';
  }
  return '₹$formattedInt';
}

String _formatIndianGrouping(String digits) {
  if (digits.length <= 3) return digits;
  final lastThree = digits.substring(digits.length - 3);
  final rest = digits.substring(0, digits.length - 3);
  final buffer = StringBuffer();
  for (int i = 0; i < rest.length; i++) {
    final posFromRight = rest.length - i;
    buffer.write(rest[i]);
    if (posFromRight > 1 && posFromRight.isOdd) {
      buffer.write(',');
    }
  }
  return '$buffer,$lastThree';
}

/// Represents a payment activity entry (sandbox/mock until backend wiring).
class PaymentTransaction {
  const PaymentTransaction({
    required this.id,
    required this.recipient,
    required this.upiId,
    required this.amountInr,
    required this.dateLabel,
    required this.purpose,
    required this.status,
    this.isSandbox = true,
    this.timestamp,
    this.riskScore,
    this.riskCategory,
    this.triggeredSignals = const [],
    this.riskExplanation,
    this.analyzedAt,
    this.qrVerificationSummary,
    this.safetyActionTaken,
    this.trustedContactAlertTriggered = false,
    this.isOnSafetyHold = false,
  });

  final String id;
  final String recipient;
  final String upiId;
  final int amountInr;
  final String dateLabel;
  final String purpose;
  final TransactionRiskStatus status;
  final bool isSandbox;
  final DateTime? timestamp;
  final int? riskScore;
  final String? riskCategory;
  final List<String> triggeredSignals;
  final String? riskExplanation;
  final DateTime? analyzedAt;
  final String? qrVerificationSummary;
  final String? safetyActionTaken;
  final bool trustedContactAlertTriggered;
  final bool isOnSafetyHold;

  int get amount => amountInr;

  /// Formats integer INR amounts with Indian/standard grouping (e.g. ₹25,000).
  String get formattedAmount => formatInrAmount(amountInr);
}

/// Trusted contact who can be notified when a high-risk payment is flagged.
class TrustedContact {
  const TrustedContact({
    required this.id,
    required this.name,
    required this.phone,
    required this.relationship,
    this.notifyOnRisk = true,
  });

  final String id;
  final String name;
  final String phone;
  final String relationship;
  final bool notifyOnRisk;

  TrustedContact copyWith({bool? notifyOnRisk}) {
    return TrustedContact(
      id: id,
      name: name,
      phone: phone,
      relationship: relationship,
      notifyOnRisk: notifyOnRisk ?? this.notifyOnRisk,
    );
  }
}

/// Dynamic safety tip model for future backend/Gemini feed integration.
class SafetyTip {
  const SafetyTip({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
  });

  final String id;
  final String title;
  final String message;
  final String category;
}

/// Notification item model (empty by default in the sandbox build).
class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestampLabel,
  });

  final String id;
  final String title;
  final String message;
  final String timestampLabel;
}

/// Local user profile and protection preference state.
class UserProfileState {
  const UserProfileState({
    required this.displayName,
    required this.accountHandle,
    this.sandboxBalance = 25000.0,
    this.protectionEnabled = true,
    this.urgencyCheckEnabled = true,
    this.trustedContactAlertsEnabled = true,
  });

  final String displayName;
  final String accountHandle;
  final double sandboxBalance;
  final bool protectionEnabled;
  final bool urgencyCheckEnabled;
  final bool trustedContactAlertsEnabled;

  String get firstName {
    final trimmed = displayName.trim();
    if (trimmed.isEmpty) return 'Lakshmi';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String get formattedSandboxBalance =>
      formatInrAmount(sandboxBalance, showDecimals: true);

  UserProfileState copyWith({
    String? displayName,
    String? accountHandle,
    double? sandboxBalance,
    bool? protectionEnabled,
    bool? urgencyCheckEnabled,
    bool? trustedContactAlertsEnabled,
  }) {
    return UserProfileState(
      displayName: displayName ?? this.displayName,
      accountHandle: accountHandle ?? this.accountHandle,
      sandboxBalance: sandboxBalance ?? this.sandboxBalance,
      protectionEnabled: protectionEnabled ?? this.protectionEnabled,
      urgencyCheckEnabled: urgencyCheckEnabled ?? this.urgencyCheckEnabled,
      trustedContactAlertsEnabled:
          trustedContactAlertsEnabled ?? this.trustedContactAlertsEnabled,
    );
  }
}
