/// Risk classification levels for RewindPay pre-payment safety analysis.
enum RiskLevel {
  low,
  medium,
  high,
  critical;

  String get label {
    switch (this) {
      case RiskLevel.low:
        return 'LOW RISK';
      case RiskLevel.medium:
        return 'MEDIUM RISK';
      case RiskLevel.high:
        return 'HIGH RISK';
      case RiskLevel.critical:
        return 'CRITICAL RISK';
    }
  }
}

/// Live status of an individual parameter check on the Payment Safety Check screen.
enum RiskCheckStatus {
  pending,
  analyzing,
  passed,
  warning,
  unavailable,
}

/// A single weighted risk or trust signal produced by an analyzer.
class RiskSignal {
  const RiskSignal({
    required this.id,
    required this.category,
    required this.title,
    required this.explanation,
    required this.weight,
  });

  final String id;
  final String category;
  final String title;
  final String explanation;
  final int weight;
}

/// Checklist item displayed on the Payment Safety Check screen.
class RiskParameterCheck {
  const RiskParameterCheck({
    required this.id,
    required this.label,
    required this.status,
    required this.detail,
    this.qrOnly = false,
  });

  final String id;
  final String label;
  final RiskCheckStatus status;
  final String detail;
  final bool qrOnly;

  RiskParameterCheck copyWith({
    RiskCheckStatus? status,
    String? detail,
  }) {
    return RiskParameterCheck(
      id: id,
      label: label,
      status: status ?? this.status,
      detail: detail ?? this.detail,
      qrOnly: qrOnly,
    );
  }
}
