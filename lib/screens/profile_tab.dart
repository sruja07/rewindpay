import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../services/dashboard_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/gradient_button.dart';

/// Profile tab displaying user details, preferences, and Logout action.
class ProfileTab extends StatelessWidget {
  ProfileTab({
    super.key,
    DashboardRepository? repository,
    required this.onOpenCheckBalance,
    required this.onOpenTrustedContacts,
    required this.onOpenHistory,
    required this.onOpenNotifications,
    required this.onLogout,
  }) : _repository = repository ?? MockDashboardRepository.instance;

  final DashboardRepository _repository;
  final VoidCallback onOpenCheckBalance;
  final VoidCallback onOpenTrustedContacts;
  final VoidCallback onOpenHistory;
  final VoidCallback onOpenNotifications;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UserProfileState>(
      valueListenable: _repository.profile,
      builder: (context, profile, _) {
        final initial = profile.firstName.isEmpty
            ? 'L'
            : profile.firstName[0].toUpperCase();

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            const Text(
              'Profile',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.cardBorder),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.deepPurple.withValues(alpha: 0.04),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      gradient: AppColors.purpleGradient,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          profile.accountHandle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: profile.protectionEnabled
                                ? AppColors.safeGreenBg
                                : AppColors.warningAmberBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            profile.protectionEnabled
                                ? 'Protection Active'
                                : 'Protection Paused',
                            style: TextStyle(
                              color: profile.protectionEnabled
                                  ? AppColors.safeGreen
                                  : AppColors.warningAmber,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Account & Safety Settings',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Material(
              color: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.cardBorder),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _ProfileActionTile(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'Check Balance',
                    subtitle: 'Verify password to view virtual balance',
                    onTap: onOpenCheckBalance,
                  ),
                  const Divider(height: 1, color: AppColors.cardBorder),
                  _ProfileActionTile(
                    icon: Icons.group_outlined,
                    title: 'Trusted Contacts',
                    subtitle: 'Manage emergency payment alerts',
                    onTap: onOpenTrustedContacts,
                  ),
                  const Divider(height: 1, color: AppColors.cardBorder),
                  _ProfileActionTile(
                    icon: Icons.receipt_long_outlined,
                    title: 'Transaction History',
                    subtitle: 'Review sandbox checks and statuses',
                    onTap: onOpenHistory,
                  ),
                  const Divider(height: 1, color: AppColors.cardBorder),
                  _ProfileActionTile(
                    icon: Icons.notifications_none_rounded,
                    title: 'Notifications',
                    subtitle: 'Safety reminders and paused alerts',
                    onTap: onOpenNotifications,
                  ),
                  const Divider(height: 1, color: AppColors.cardBorder),
                  SwitchListTile.adaptive(
                    value: profile.protectionEnabled,
                    activeTrackColor: AppColors.primaryViolet,
                    secondary: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.softLavender,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.primaryViolet,
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Pre-Payment Safety Check',
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                      ),
                    ),
                    onChanged: _repository.setProtectionEnabled,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            GradientPrimaryButton(
              label: 'Logout',
              icon: const Icon(
                Icons.logout,
                size: 18,
                color: Colors.white,
              ),
              onPressed: onLogout,
            ),
          ],
        );
      },
    );
  }
}

class _ProfileActionTile extends StatelessWidget {
  const _ProfileActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.softLavender,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: AppColors.primaryViolet, size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.w600,
          fontSize: 14.5,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: AppColors.secondaryText,
          fontSize: 12.5,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.secondaryText,
      ),
    );
  }
}
