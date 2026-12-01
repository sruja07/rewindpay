import 'dart:async';
import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../models/risk_analysis_result.dart';
import '../models/risk_signal.dart';
import '../services/payment_risk_engine.dart';
import '../theme/app_theme.dart';
import 'payment_risk_result_screen.dart';

/// Outcome returned from the pre-payment safety flow.
enum PaymentSafetyOutcome {
  confirmed,
  held,
  cancelled,
}

class PaymentSafetyFlowResult {
  const PaymentSafetyFlowResult({
    required this.outcome,
    required this.analysis,
  });

  final PaymentSafetyOutcome outcome;
  final RiskAnalysisResult analysis;
}

/// Live Pre-Payment Safety Check screen backed by [PaymentRiskEngine].
class PaymentSafetyCheckScreen extends StatefulWidget {
  const PaymentSafetyCheckScreen({
    super.key,
    required this.request,
    required this.history,
    required this.trustedContacts,
    this.engine = const PaymentRiskEngine(),
  });

  final PaymentRiskRequest request;
  final List<PaymentTransaction> history;
  final List<TrustedContact> trustedContacts;
  final PaymentRiskEngine engine;

  @override
  State<PaymentSafetyCheckScreen> createState() =>
      _PaymentSafetyCheckScreenState();
}

class _PaymentSafetyCheckScreenState extends State<PaymentSafetyCheckScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late RiskAnalysisResult _result;
  late List<RiskParameterCheck> _displayedChecks;
  bool _cancelled = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _result = widget.engine.evaluate(
      request: widget.request,
      history: widget.history,
      trustedContacts: widget.trustedContacts,
    );

    _displayedChecks = _result.parameterChecks
        .map((c) => c.copyWith(status: RiskCheckStatus.pending))
        .toList();

    _runLiveChecklist();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _runLiveChecklist() async {
    for (int i = 0; i < _result.parameterChecks.length; i++) {
      if (!mounted || _cancelled) return;
      setState(() {
        _displayedChecks[i] =
            _displayedChecks[i].copyWith(status: RiskCheckStatus.analyzing);
      });
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (!mounted || _cancelled) return;
      setState(() {
        _displayedChecks[i] = _result.parameterChecks[i];
      });
    }

    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted || _cancelled) return;

    final outcome = await Navigator.of(context).push<PaymentSafetyOutcome>(
      MaterialPageRoute(
        builder: (_) => PaymentRiskResultScreen(
          request: widget.request,
          analysis: _result,
        ),
      ),
    );

    if (!mounted) return;
    Navigator.of(context).pop(
      PaymentSafetyFlowResult(
        outcome: outcome ?? PaymentSafetyOutcome.cancelled,
        analysis: _result,
      ),
    );
  }

  void _cancelAnalysis() {
    _cancelled = true;
    Navigator.of(context).pop(
      PaymentSafetyFlowResult(
        outcome: PaymentSafetyOutcome.cancelled,
        analysis: _result,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.deepPurple,
        foregroundColor: AppColors.white,
        elevation: 0,
        title: const Text(
          'Payment Safety Check',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: _cancelAnalysis,
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.cardBorder),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.deepPurple.withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    ScaleTransition(
                      scale: Tween<double>(begin: 0.94, end: 1.06)
                          .animate(_pulseController),
                      child: Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.headerGradient,
                          boxShadow: [
                            BoxShadow(
                              color:
                                  AppColors.primaryViolet.withValues(alpha: 0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.psychology_rounded,
                          color: AppColors.white,
                          size: 42,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Analyzing Transaction...',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Checking transaction patterns, user behavior and scam indicators.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const LinearProgressIndicator(
                      color: AppColors.primaryViolet,
                      backgroundColor: AppColors.softLavender,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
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
                      'Live Parameter Checklist',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final check in _displayedChecks)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _CheckRow(check: check),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this.check});

  final RiskParameterCheck check;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color, String badge) = switch (check.status) {
      RiskCheckStatus.pending => (
          Icons.radio_button_unchecked_rounded,
          AppColors.secondaryText,
          'Pending'
        ),
      RiskCheckStatus.analyzing => (
          Icons.sync_rounded,
          AppColors.primaryViolet,
          'Analyzing'
        ),
      RiskCheckStatus.passed => (
          Icons.check_circle_rounded,
          AppColors.safeGreen,
          'Passed'
        ),
      RiskCheckStatus.warning => (
          Icons.warning_amber_rounded,
          AppColors.warningAmber,
          'Warning'
        ),
      RiskCheckStatus.unavailable => (
          Icons.info_outline_rounded,
          AppColors.secondaryText,
          'Unavailable'
        ),
    };

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      check.label,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    badge,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                check.detail,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
