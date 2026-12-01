import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../services/dashboard_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard/transaction_tile.dart';

/// Reusable Transaction History view used both as a standalone pushed route
/// and inside the History tab of the bottom navigation bar.
class TransactionHistoryView extends StatefulWidget {
  TransactionHistoryView({
    super.key,
    DashboardRepository? repository,
    this.showHeaderTitle = false,
  }) : _repository = repository ?? MockDashboardRepository.instance;

  final DashboardRepository _repository;
  final bool showHeaderTitle;

  @override
  State<TransactionHistoryView> createState() => _TransactionHistoryViewState();
}

class _TransactionHistoryViewState extends State<TransactionHistoryView> {
  TransactionRiskStatus? _selectedFilter;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<PaymentTransaction>>(
      valueListenable: widget._repository.transactions,
      builder: (context, transactions, _) {
        final filtered = _selectedFilter == null
            ? transactions
            : transactions
                .where((tx) => tx.status == _selectedFilter)
                .toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            if (widget.showHeaderTitle) ...[
              const Text(
                'Transaction History',
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 6),
            ],
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.softLavender,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppColors.accentLavender.withValues(alpha: 0.65),
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 18,
                    color: AppColors.deepPurple,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Sample sandbox transactions shown for safety review demos.',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 12.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChipButton(
                    label: 'All',
                    selected: _selectedFilter == null,
                    onTap: () => setState(() => _selectedFilter = null),
                  ),
                  const SizedBox(width: 8),
                  for (final status in TransactionRiskStatus.values) ...[
                    _FilterChipButton(
                      label: status.label,
                      selected: _selectedFilter == status,
                      onTap: () => setState(() => _selectedFilter = status),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (filtered.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 40,
                      color: AppColors.secondaryText,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No ${_selectedFilter?.label.toLowerCase() ?? ''} transactions yet.',
                      style: const TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              )
            else
              for (final tx in filtered) ...[
                TransactionTile(transaction: tx, showPurpose: true),
                const SizedBox(height: 12),
              ],
          ],
        );
      },
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primaryViolet,
      backgroundColor: AppColors.white,
      side: BorderSide(
        color: selected ? AppColors.primaryViolet : AppColors.cardBorder,
      ),
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppColors.text,
        fontWeight: FontWeight.w600,
        fontSize: 12.5,
      ),
      showCheckmark: false,
    );
  }
}

/// Standalone Transaction History screen with back navigation.
class TransactionHistoryScreen extends StatelessWidget {
  TransactionHistoryScreen({
    super.key,
    DashboardRepository? repository,
  }) : _repository = repository ?? MockDashboardRepository.instance;

  final DashboardRepository _repository;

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
          'Transaction History',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
      ),
      body: SafeArea(
        child: TransactionHistoryView(repository: _repository),
      ),
    );
  }
}
