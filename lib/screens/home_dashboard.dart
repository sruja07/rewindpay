import 'package:flutter/material.dart';
import '../models/dashboard_models.dart';
import '../services/auth_service.dart';
import '../services/dashboard_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard/check_payment_card.dart';
import '../widgets/dashboard/dashboard_header.dart';
import '../widgets/dashboard/protection_status_card.dart';
import '../widgets/dashboard/quick_actions_row.dart';
import '../widgets/dashboard/safety_tip_card.dart';
import '../widgets/dashboard/transaction_tile.dart';
import 'profile_tab.dart';
import 'safety_tab.dart';
import 'transaction_history_screen.dart';

/// Main post-authentication shell containing the 4-tab bottom navigation bar
/// (Home, History, Safety, Profile) and the RewindPay Main Dashboard.
class HomeDashboard extends StatefulWidget {
  HomeDashboard({
    super.key,
    this.userLabel,
    DashboardRepository? repository,
  }) : _repository = repository ?? MockDashboardRepository.instance;

  final String? userLabel;
  final DashboardRepository _repository;

  @override
  State<HomeDashboard> createState() => _HomeDashboardState();
}

class _HomeDashboardState extends State<HomeDashboard> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    if (widget.userLabel != null) {
      widget._repository.configureUser(widget.userLabel);
    }
    if (widget._repository is MockDashboardRepository) {
      final repo = widget._repository as MockDashboardRepository;
      repo.syncWalletFromSupabase();
      repo.syncTransactionsFromSupabase();
    }
  }

  void _openPaymentScreen() {
    Navigator.of(context).pushNamed('/payment');
  }

  void _openScanPayScreen() {
    Navigator.of(context).pushNamed('/scan');
  }

  void _openTrustedContacts() {
    Navigator.of(context).pushNamed('/trusted-contacts');
  }

  void _openTransactionHistory() {
    Navigator.of(context).pushNamed('/history');
  }

  void _openNotifications() {
    Navigator.of(context).pushNamed('/notifications');
  }

  void _openCheckBalance() {
    Navigator.of(context).pushNamed('/check-balance');
  }

  void _handleLogout() {
    AuthService.resetSession();
    Navigator.of(context).pushReplacementNamed('/get-started');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            _DashboardHomeView(
              repository: widget._repository,
              isDemoMode: widget.userLabel == null,
              onLoginTap: () => Navigator.of(context)
                  .pushNamed('/get-started', arguments: true),
              onRegisterTap: () => Navigator.of(context)
                  .pushNamed('/get-started', arguments: false),
              onNotificationsTap: _openNotifications,
              onProtectionCardTap: () => setState(() => _selectedIndex = 2),
              onSendMoneyTap: _openPaymentScreen,
              onScanPayTap: _openScanPayScreen,
              onCheckBalanceTap: _openCheckBalance,
              onTrustedContactsTap: _openTrustedContacts,
              onHistoryTap: _openTransactionHistory,
              onSafetyTipTap: () => setState(() => _selectedIndex = 2),
            ),
            TransactionHistoryView(
              repository: widget._repository,
              showHeaderTitle: true,
            ),
            SafetyTab(
              repository: widget._repository,
              onOpenTrustedContacts: _openTrustedContacts,
            ),
            ProfileTab(
              repository: widget._repository,
              onOpenCheckBalance: _openCheckBalance,
              onOpenTrustedContacts: _openTrustedContacts,
              onOpenHistory: _openTransactionHistory,
              onOpenNotifications: _openNotifications,
              onLogout: _handleLogout,
            ),
          ],
        ),
      ),
      bottomNavigationBar: _DashboardBottomNav(
        selectedIndex: _selectedIndex,
        onSelect: (index) => setState(() => _selectedIndex = index),
      ),
    );
  }
}

class _DashboardHomeView extends StatelessWidget {
  const _DashboardHomeView({
    required this.repository,
    required this.isDemoMode,
    required this.onLoginTap,
    required this.onRegisterTap,
    required this.onNotificationsTap,
    required this.onProtectionCardTap,
    required this.onSendMoneyTap,
    required this.onScanPayTap,
    required this.onCheckBalanceTap,
    required this.onTrustedContactsTap,
    required this.onHistoryTap,
    required this.onSafetyTipTap,
  });

  final DashboardRepository repository;
  final bool isDemoMode;
  final VoidCallback onLoginTap;
  final VoidCallback onRegisterTap;
  final VoidCallback onNotificationsTap;
  final VoidCallback onProtectionCardTap;
  final VoidCallback onSendMoneyTap;
  final VoidCallback onScanPayTap;
  final VoidCallback onCheckBalanceTap;
  final VoidCallback onTrustedContactsTap;
  final VoidCallback onHistoryTap;
  final VoidCallback onSafetyTipTap;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UserProfileState>(
      valueListenable: repository.profile,
      builder: (context, profile, _) {
        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ValueListenableBuilder<List<AppNotificationItem>>(
                valueListenable: repository.notifications,
                builder: (context, alerts, _) {
                  return DashboardHeader(
                    firstName: profile.firstName,
                    isDemoMode: isDemoMode,
                    onLoginTap: onLoginTap,
                    onRegisterTap: onRegisterTap,
                    onNotificationsTap: onNotificationsTap,
                    hasUnreadNotifications: alerts.isNotEmpty,
                  );
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProtectionStatusCard(
                      isActive: profile.protectionEnabled,
                      onTap: onProtectionCardTap,
                    ),
                    const SizedBox(height: 18),
                    CheckPaymentCard(onSendMoneyTap: onSendMoneyTap),
                    const SizedBox(height: 22),
                    QuickActionsRow(
                      onSendMoneyTap: onSendMoneyTap,
                      onScanPayTap: onScanPayTap,
                      onCheckBalanceTap: onCheckBalanceTap,
                      onTrustedContactsTap: onTrustedContactsTap,
                      onHistoryTap: onHistoryTap,
                      onNotificationsTap: onNotificationsTap,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Recent Activity',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.text,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: onHistoryTap,
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'View All',
                            style: TextStyle(
                              color: AppColors.primaryViolet,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ValueListenableBuilder<List<PaymentTransaction>>(
                      valueListenable: repository.transactions,
                      builder: (context, transactions, _) {
                        final recent = transactions.take(3).toList();
                        return Column(
                          children: [
                            for (final tx in recent) ...[
                              TransactionTile(transaction: tx),
                              const SizedBox(height: 10),
                            ],
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    SafetyTipCard(
                      tip: repository.todayTip,
                      onTap: onSafetyTipTap,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DashboardBottomNav extends StatelessWidget {
  const _DashboardBottomNav({
    required this.selectedIndex,
    required this.onSelect,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        border: const Border(top: BorderSide(color: AppColors.cardBorder)),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepPurple.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: AppColors.white,
          indicatorColor: AppColors.softLavender,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final isSelected = states.contains(WidgetState.selected);
            return TextStyle(
              color: isSelected
                  ? AppColors.primaryViolet
                  : AppColors.secondaryText,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 12,
            );
          }),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            final isSelected = states.contains(WidgetState.selected);
            return IconThemeData(
              color: isSelected
                  ? AppColors.primaryViolet
                  : AppColors.secondaryText,
              size: 23,
            );
          }),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: onSelect,
          animationDuration: const Duration(milliseconds: 280),
          height: 68,
          elevation: 0,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'History',
            ),
            NavigationDestination(
              icon: Icon(Icons.shield_outlined),
              selectedIcon: Icon(Icons.shield_rounded),
              label: 'Safety',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
