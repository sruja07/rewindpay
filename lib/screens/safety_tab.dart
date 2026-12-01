import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../services/dashboard_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard/protection_status_card.dart';
import '../widgets/dashboard/safety_tip_card.dart';

/// Safety tab displaying protection controls, settings, and scam-prevention tips.
class SafetyTab extends StatelessWidget {
  SafetyTab({
    super.key,
    DashboardRepository? repository,
    required this.onOpenTrustedContacts,
  }) : _repository = repository ?? MockDashboardRepository.instance;

  final DashboardRepository _repository;
  final VoidCallback onOpenTrustedContacts;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UserProfileState>(
      valueListenable: _repository.profile,
      builder: (context, profile, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            const Text(
              'Safety & Protection',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Manage local payment protection preferences and review scam-prevention tips.',
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            ProtectionStatusCard(isActive: profile.protectionEnabled),
            const SizedBox(height: 18),
            Material(
              color: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppColors.cardBorder),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    value: profile.protectionEnabled,
                    activeTrackColor: AppColors.primaryViolet,
                    title: const Text(
                      'RewindPay Protection',
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: const Text(
                      'Check sandbox payments before confirming',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12.5,
                      ),
                    ),
                    onChanged: _repository.setProtectionEnabled,
                  ),
                  const Divider(height: 1, color: AppColors.cardBorder),
                  SwitchListTile.adaptive(
                    value: profile.urgencyCheckEnabled,
                    activeTrackColor: AppColors.primaryViolet,
                    title: const Text(
                      'Urgency Signal Prompts',
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: const Text(
                      'Highlight pressure or KYC-scam keywords',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12.5,
                      ),
                    ),
                    onChanged: _repository.setUrgencyCheckEnabled,
                  ),
                  const Divider(height: 1, color: AppColors.cardBorder),
                  SwitchListTile.adaptive(
                    value: profile.trustedContactAlertsEnabled,
                    activeTrackColor: AppColors.primaryViolet,
                    title: const Text(
                      'Trusted Contact Escalation',
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    subtitle: const Text(
                      'Prepare alerts for trusted contacts on risky payments',
                      style: TextStyle(
                        color: AppColors.secondaryText,
                        fontSize: 12.5,
                      ),
                    ),
                    onChanged: _repository.setTrustedContactAlertsEnabled,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Material(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: const BorderSide(color: AppColors.cardBorder),
                ),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.softLavender,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.group_outlined,
                    color: AppColors.primaryViolet,
                  ),
                ),
                title: const Text(
                  'Manage Trusted Contacts',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                  ),
                ),
                subtitle: const Text(
                  'Add or update who gets notified',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 12.5,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.secondaryText,
                ),
                onTap: onOpenTrustedContacts,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Scam Prevention Tips',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            for (final tip in _repository.safetyTips) ...[
              SafetyTipCard(tip: tip),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}
