import 'package:flutter/material.dart';
import '../models/risk_analysis_result.dart';
import '../models/risk_signal.dart';
import '../services/payment_risk_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_button.dart';
import 'payment_safety_check_screen.dart';

/// Displays the transparent Pre-Payment Risk Analysis result and enforces
/// level-appropriate confirmation, pause, or Safety Hold controls.
class PaymentRiskResultScreen extends StatefulWidget {
  const PaymentRiskResultScreen({
    super.key,
    required this.request,
    required this.analysis,
  });

  final PaymentRiskRequest request;
  final RiskAnalysisResult analysis;

  @override
  State<PaymentRiskResultScreen> createState() =>
      _PaymentRiskResultScreenState();
}

class _PaymentRiskResultScreenState extends State<PaymentRiskResultScreen> {
  bool _reviewAcknowledged = false;
  String? _faceVerificationMessage;

  void _attemptFaceVerification() {
    setState(() {
      _faceVerificationMessage =
          'Face scanner unavailable on this build. Payment remains on Safety Hold and cannot be auto-released.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final level = widget.analysis.level;
    final (
      IconData icon,
      Color accent,
      Color bg,
      String headline,
    ) = switch (level) {
      RiskLevel.low => (
          Icons.verified_user_rounded,
          AppColors.safeGreen,
          AppColors.safeGreenBg,
          'Payment Appears Safe',
        ),
      RiskLevel.medium => (
          Icons.warning_amber_rounded,
          AppColors.warningAmber,
          AppColors.warningAmberBg,
          'Proceed With Caution',
        ),
      RiskLevel.high => (
          Icons.gpp_maybe_rounded,
          AppColors.dangerRed,
          AppColors.dangerRedBg,
          'Potential Scam Detected',
        ),
      RiskLevel.critical => (
          Icons.gpp_bad_rounded,
          AppColors.dangerRed,
          AppColors.dangerRedBg,
          'Critical Risk Detected',
        ),
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.deepPurple,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text(
          'Risk Analysis Result',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: bg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: accent, size: 36),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      headline,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Risk Score: ${widget.analysis.score}/100 • ${level.label}',
                        style: TextStyle(
                          color: accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'To: ${widget.request.recipient} • ₹${widget.request.amount}',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Explanations Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Why this score was assigned',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final reason in widget.analysis.explanations)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              level == RiskLevel.low
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.info_outline_rounded,
                              size: 18,
                              color: accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                reason,
                                style: const TextStyle(
                                  color: AppColors.text,
                                  fontSize: 13.5,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),

              if (widget.analysis.safetyHold.isHeld) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.dangerRedBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.dangerRed.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.lock_clock_rounded,
                            color: AppColors.dangerRed,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Safety Hold Active',
                            style: TextStyle(
                              color: AppColors.dangerRed,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        widget.analysis.safetyHold.reason,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Trusted Contact Alert: ${widget.analysis.trustedContactAlert.statusLabel} — ${widget.analysis.trustedContactAlert.message}',
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 12.5,
                        ),
                      ),
                      if (_faceVerificationMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _faceVerificationMessage!,
                          style: const TextStyle(
                            color: AppColors.dangerRed,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              if (level == RiskLevel.medium || level == RiskLevel.high) ...[
                const SizedBox(height: 14),
                CheckboxListTile(
                  value: _reviewAcknowledged,
                  onChanged: (v) =>
                      setState(() => _reviewAcknowledged = v ?? false),
                  contentPadding: EdgeInsets.zero,
                  activeColor: AppColors.primaryViolet,
                  title: const Text(
                    'I have reviewed the recipient and risk signals and want to proceed.',
                    style: TextStyle(
                      color: AppColors.text,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 20),
              if (level == RiskLevel.low)
                GradientPrimaryButton(
                  label: 'Continue to Payment',
                  onPressed: () =>
                      Navigator.of(context).pop(PaymentSafetyOutcome.confirmed),
                )
              else if (level == RiskLevel.medium)
                GradientPrimaryButton(
                  label: 'Review and Continue',
                  onPressed: _reviewAcknowledged
                      ? () => Navigator.of(context)
                          .pop(PaymentSafetyOutcome.confirmed)
                      : null,
                )
              else if (level == RiskLevel.high)
                GradientPrimaryButton(
                  label: 'Pause & Review',
                  onPressed: _reviewAcknowledged
                      ? () => Navigator.of(context)
                          .pop(PaymentSafetyOutcome.confirmed)
                      : null,
                )
              else
                Column(
                  children: [
                    GradientPrimaryButton(
                      label: 'Verify Face & Hold',
                      onPressed: _attemptFaceVerification,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context)
                            .pop(PaymentSafetyOutcome.held),
                        child: const Text('Keep on Safety Hold'),
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.of(context).pop(PaymentSafetyOutcome.cancelled),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.dangerRed,
                    side: const BorderSide(color: AppColors.dangerRed),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Cancel Payment',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
