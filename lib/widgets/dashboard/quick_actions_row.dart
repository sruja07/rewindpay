import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// 3-column Quick Actions grid on the Main Dashboard.
class QuickActionsRow extends StatelessWidget {
  const QuickActionsRow({
    super.key,
    required this.onSendMoneyTap,
    required this.onScanPayTap,
    required this.onCheckBalanceTap,
    required this.onTrustedContactsTap,
    required this.onHistoryTap,
    required this.onNotificationsTap,
  });

  final VoidCallback onSendMoneyTap;
  final VoidCallback onScanPayTap;
  final VoidCallback onCheckBalanceTap;
  final VoidCallback onTrustedContactsTap;
  final VoidCallback onHistoryTap;
  final VoidCallback onNotificationsTap;

  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        icon: Icons.send_rounded,
        label: 'Send Money',
        onTap: onSendMoneyTap,
      ),
      (
        icon: Icons.qr_code_scanner_rounded,
        label: 'Scan & Pay',
        onTap: onScanPayTap,
      ),
      (
        icon: Icons.account_balance_wallet_outlined,
        label: 'Check Balance',
        onTap: onCheckBalanceTap,
      ),
      (
        icon: Icons.group_outlined,
        label: 'Trusted Contacts',
        onTap: onTrustedContactsTap,
      ),
      (
        icon: Icons.receipt_long_outlined,
        label: 'Transaction History',
        onTap: onHistoryTap,
      ),
      (
        icon: Icons.notifications_none_rounded,
        label: 'Notifications',
        onTap: onNotificationsTap,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: actions.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.96,
          ),
          itemBuilder: (context, index) {
            final item = actions[index];
            return _QuickActionTile(
              icon: item.icon,
              label: item.label,
              onTap: item.onTap,
            );
          },
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: [
              BoxShadow(
                color: AppColors.deepPurple.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.softLavender,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: AppColors.primaryViolet,
                  size: 20,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
