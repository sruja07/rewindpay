import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../services/dashboard_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/auth_text_field.dart';
import '../widgets/gradient_button.dart';

/// Sandbox Payment Check screen for evaluating a payment before sending.
class PaymentScreen extends StatefulWidget {
  PaymentScreen({
    super.key,
    DashboardRepository? repository,
  }) : _repository = repository ?? MockDashboardRepository.instance;

  final DashboardRepository _repository;

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _recipientController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _purposeController = TextEditingController();

  static const List<String> _quickPurposes = [
    'Coffee & Snacks',
    'Friends & Family',
    'Utility Bill',
    'Urgent KYC / Verification',
  ];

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

  List<String> _evaluateRiskSignals({
    required String recipient,
    required int amount,
    required String purpose,
  }) {
    final signals = <String>[];
    final combined = '${recipient.toLowerCase()} ${purpose.toLowerCase()}';

    if (amount >= 10000) {
      signals.add('High transfer amount (₹$amount) flagged for pause-and-verify.');
    }
    const urgencyKeywords = [
      'urgent',
      'kyc',
      'suspend',
      'block',
      'refund',
      'lottery',
      'prize',
      'loan',
      'fee',
      'verify',
      'unknown',
    ];
    for (final keyword in urgencyKeywords) {
      if (combined.contains(keyword)) {
        signals.add(
          'Urgency or social-engineering phrase detected ("$keyword").',
        );
        break;
      }
    }
    return signals;
  }

  Future<void> _handleContinue() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final recipient = _recipientController.text.trim();
    final amount = int.parse(_amountController.text.replaceAll(',', '').trim());
    final purpose = _purposeController.text.trim();

    final signals = _evaluateRiskSignals(
      recipient: recipient,
      amount: amount,
      purpose: purpose,
    );
    final isFlagged = signals.isNotEmpty;

    final decision = await showModalBottomSheet<TransactionRiskStatus>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            20,
            24,
            24 + MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.cardBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isFlagged
                          ? AppColors.warningAmberBg
                          : AppColors.safeGreenBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      isFlagged
                          ? Icons.warning_amber_rounded
                          : Icons.verified_user_rounded,
                      color: isFlagged
                          ? AppColors.warningAmber
                          : AppColors.safeGreen,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isFlagged
                              ? 'Pause & Verify Signals'
                              : 'Sandbox Check Complete',
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'To: $recipient • ₹$amount',
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (isFlagged) ...[
                for (final signal in signals)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: AppColors.warningAmber,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            signal,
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
              ] else
                const Text(
                  'No urgency or suspicious patterns were detected in this sandbox check.',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
              const SizedBox(height: 20),
              GradientPrimaryButton(
                label: isFlagged
                    ? 'Mark Reviewed (Sandbox)'
                    : 'Confirm Sandbox Payment',
                onPressed: () {
                  Navigator.of(sheetContext).pop(
                    isFlagged
                        ? TransactionRiskStatus.reviewed
                        : TransactionRiskStatus.safe,
                  );
                },
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.deepPurple,
                    side: const BorderSide(color: AppColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.of(sheetContext)
                      .pop(TransactionRiskStatus.cancelled),
                  child: const Text(
                    'Cancel Payment',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted || decision == null) return;

    final tx = PaymentTransaction(
      id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
      recipient: recipient,
      upiId: recipient.contains('@')
          ? recipient
          : '${recipient.toLowerCase().replaceAll(' ', '')}@sandbox',
      amountInr: amount,
      dateLabel: 'Just now (Sandbox)',
      purpose: purpose,
      status: decision,
    );
    widget._repository.addSandboxTransaction(tx);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          decision == TransactionRiskStatus.cancelled
              ? 'Sandbox payment to $recipient cancelled.'
              : 'Sandbox payment recorded as ${decision.label}.',
        ),
        backgroundColor: decision == TransactionRiskStatus.cancelled
            ? AppColors.deepPurple
            : AppColors.safeGreen,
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
