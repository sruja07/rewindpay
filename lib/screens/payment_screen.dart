import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../models/risk_analysis_result.dart';
import '../models/risk_signal.dart';
import '../services/dashboard_repository.dart';
import '../services/payment_risk_engine.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/gradient_button.dart';
import 'payment_safety_check_screen.dart';

/// Sandbox Payment Check screen for evaluating a payment before sending.
class PaymentScreen extends StatefulWidget {
  PaymentScreen({
    super.key,
    DashboardRepository? repository,
    this.initialRecipient,
    this.initialPurpose,
    this.isQrPayment = false,
    this.qrMetadata,
  }) : _repository = repository ?? MockDashboardRepository.instance;

  final DashboardRepository _repository;
  final String? initialRecipient;
  final String? initialPurpose;
  final bool isQrPayment;
  final QrPaymentMetadata? qrMetadata;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _recipientController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _purposeController = TextEditingController();
  bool _reportedScamContext = false;
  bool _reportedRemoteAccess = false;
  bool _isSubmitting = false;

  static const List<String> _quickPurposes = [
    'Coffee & Snacks',
    'Friends & Family',
    'Utility Bill',
    'Urgent KYC / Verification',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialRecipient != null &&
        widget.initialRecipient!.trim().isNotEmpty) {
      _recipientController.text = widget.initialRecipient!.trim();
    }
    if (widget.initialPurpose != null &&
        widget.initialPurpose!.trim().isNotEmpty) {
      _purposeController.text = widget.initialPurpose!.trim();
    }
  }

  @override
  void dispose() {
    _recipientController.dispose();
    _amountController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  String? _validateRecipient(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Recipient name or UPI ID is required';
    }
    if (value.trim().length < 2) {
      return 'Enter a valid recipient name or UPI ID';
    }
    return null;
  }

  String? _validateAmount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Amount is required';
    }
    final cleaned = value.replaceAll(',', '').trim();
    final parsed = int.tryParse(cleaned);
    if (parsed == null || parsed <= 0) {
      return 'Enter a valid amount in ₹';
    }
    if (parsed > 500000) {
      return 'Sandbox limit is ₹5,00,000';
    }
    return null;
  }

  String? _validatePurpose(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Payment purpose is required';
    }
    return null;
  }

  Future<void> _handleContinue() async {
    if (_isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    final recipient = _recipientController.text.trim();
    final amount = int.parse(_amountController.text.replaceAll(',', '').trim());
    final purpose = _purposeController.text.trim();

    final request = PaymentRiskRequest(
      recipient: recipient,
      amount: amount,
      note: purpose,
      isQrPayment: widget.isQrPayment,
      qrMetadata: widget.qrMetadata,
      userReportedScamContext: _reportedScamContext,
      userReportedRemoteAccess: _reportedRemoteAccess,
    );

    final flowResult = await Navigator.of(context).push<PaymentSafetyFlowResult>(
      MaterialPageRoute(
        builder: (_) => PaymentSafetyCheckScreen(
          request: request,
          history: widget._repository.transactions.value,
          trustedContacts: widget._repository.trustedContacts.value,
        ),
      ),
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (flowResult == null) return;

    final analysis = flowResult.analysis;
    final outcome = flowResult.outcome;

    final status = switch (outcome) {
      PaymentSafetyOutcome.cancelled => TransactionRiskStatus.cancelled,
      PaymentSafetyOutcome.held => TransactionRiskStatus.cancelled,
      PaymentSafetyOutcome.confirmed =>
        analysis.level == RiskLevel.low
            ? TransactionRiskStatus.safe
            : TransactionRiskStatus.reviewed,
    };

    final actionLabel = switch (outcome) {
      PaymentSafetyOutcome.cancelled => 'Cancelled',
      PaymentSafetyOutcome.held => 'Safety Hold',
      PaymentSafetyOutcome.confirmed => 'Confirmed (Sandbox)',
    };

    final tx = PaymentTransaction(
      id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
      recipient: recipient,
      upiId: recipient.contains('@')
          ? recipient
          : '${recipient.toLowerCase().replaceAll(' ', '')}@sandbox',
      amountInr: amount,
      dateLabel: outcome == PaymentSafetyOutcome.held
          ? 'On Safety Hold'
          : 'Just now (Sandbox)',
      purpose: purpose,
      status: status,
      timestamp: analysis.analyzedAt,
      riskScore: analysis.score,
      riskCategory: analysis.level.label,
      triggeredSignals:
          analysis.signals.map((s) => s.title).toList(growable: false),
      riskExplanation: analysis.explanations.join(' '),
      analyzedAt: analysis.analyzedAt,
      qrVerificationSummary: analysis.qrVerificationSummary,
      safetyActionTaken: actionLabel,
      trustedContactAlertTriggered: analysis.trustedContactAlert.triggered,
      isOnSafetyHold: outcome == PaymentSafetyOutcome.held,
    );
    widget._repository.addSandboxTransaction(tx);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          outcome == PaymentSafetyOutcome.cancelled
              ? 'Sandbox payment to $recipient cancelled.'
              : outcome == PaymentSafetyOutcome.held
                  ? 'Payment placed on Safety Hold (Score: ${analysis.score}/100).'
                  : 'Sandbox payment recorded as ${status.label} (Score: ${analysis.score}/100).',
        ),
        backgroundColor: outcome == PaymentSafetyOutcome.confirmed
            ? AppColors.safeGreen
            : AppColors.deepPurple,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.deepPurple),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Check a Payment',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.softLavender,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.accentLavender.withValues(alpha: 0.7),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.science_outlined,
                        color: AppColors.deepPurple,
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Sandbox Mode — Simulated pre-payment check. No real bank or UPI transfer is executed.',
                          style: TextStyle(
                            color: AppColors.text,
                            fontSize: 12.5,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                AuthTextField(
                  controller: _recipientController,
                  label: 'Recipient name or UPI ID',
                  hintText: 'e.g. Rahul or shop@okaxis',
                  icon: Icons.person_outline,
                  validator: _validateRecipient,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 18),
                AuthTextField(
                  controller: _amountController,
                  label: 'Amount (₹)',
                  hintText: 'e.g. 1200',
                  keyboardType: TextInputType.number,
                  icon: Icons.currency_rupee_rounded,
                  validator: _validateAmount,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 18),
                AuthTextField(
                  controller: _purposeController,
                  label: 'Payment purpose',
                  hintText: 'Why are you sending this payment?',
                  icon: Icons.edit_note_rounded,
                  validator: _validatePurpose,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: _handleContinue,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _quickPurposes.map((purpose) {
                    return ActionChip(
                      label: Text(
                        purpose,
                        style: const TextStyle(
                          color: AppColors.deepPurple,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      backgroundColor: AppColors.white,
                      side: const BorderSide(color: AppColors.cardBorder),
                      onPressed: () {
                        _purposeController.text = purpose;
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 28),
                GradientPrimaryButton(
                  label: 'Continue',
                  icon: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  onPressed: _handleContinue,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
