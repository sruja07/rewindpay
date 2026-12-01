import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';

/// Compact four-tile Quick Actions row on the Main Dashboard.
class QuickActionsRow extends StatelessWidget {
  const QuickActionsRow({
    super.key,
    required this.onSendMoneyTap,
    required this.onScanPayTap,
    required this.onTrustedContactsTap,
    required this.onHistoryTap,
  });

  final VoidCallback onSendMoneyTap;
  final VoidCallback onScanPayTap;
  final VoidCallback onTrustedContactsTap;
  final VoidCallback onHistoryTap;

  @override
  Widget build(BuildContext context) {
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
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _QuickActionTile(
              width: (MediaQuery.of(context).size.width - 50) / 4,
              icon: Icons.send_rounded,
              label: 'Send',
              onTap: onSendMoneyTap,
            ),
            _QuickActionTile(
              width: (MediaQuery.of(context).size.width - 50) / 4,
              icon: Icons.qr_code_scanner_rounded,
              label: 'Scan',
              onTap: onScanPayTap,
            ),
            _QuickActionTile(
              width: (MediaQuery.of(context).size.width - 50) / 4,
              icon: Icons.group_outlined,
              label: 'Contacts',
              onTap: onTrustedContactsTap,
            ),
            _QuickActionTile(
              width: (MediaQuery.of(context).size.width - 50) / 4,
              icon: Icons.receipt_long_outlined,
              label: 'History',
              onTap: onHistoryTap,
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.width,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Material(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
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
              mainAxisSize: MainAxisSize.min,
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
                const SizedBox(height: 10),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
