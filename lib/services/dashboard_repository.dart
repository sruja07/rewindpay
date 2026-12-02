import 'package:flutter/foundation.dart';
import '../core/services/supabase_service.dart';
import '../models/dashboard_models.dart';
import 'transaction_service.dart';
import 'wallet_service.dart';

/// Abstraction for dashboard data so mock data can be replaced with
/// FastAPI / Supabase / Gemini API calls without rewriting UI widgets.
abstract class DashboardRepository {
  ValueListenable<UserProfileState> get profile;
  ValueListenable<List<PaymentTransaction>> get transactions;
  ValueListenable<List<TrustedContact>> get trustedContacts;
  ValueListenable<List<AppNotificationItem>> get notifications;
  SafetyTip get todayTip;
  List<SafetyTip> get safetyTips;

  void configureUser(String? userLabel);
  void setProtectionEnabled(bool enabled);
  void setUrgencyCheckEnabled(bool enabled);
  void setTrustedContactAlertsEnabled(bool enabled);
  void addSandboxTransaction(PaymentTransaction transaction);
  void addTrustedContact({
    required String name,
    required String phone,
    required String relationship,
  });
  void toggleTrustedContactAlert(String id, bool enabled);
}

/// In-memory mock implementation used during the UI / sandbox phase.
class MockDashboardRepository implements DashboardRepository {
  MockDashboardRepository._() {
    _resetData();
  }

  static final MockDashboardRepository instance = MockDashboardRepository._();

  late final ValueNotifier<UserProfileState> _profile =
      ValueNotifier<UserProfileState>(_defaultProfile());
  late final ValueNotifier<List<PaymentTransaction>> _transactions =
      ValueNotifier<List<PaymentTransaction>>(_initialTransactions());
  late final ValueNotifier<List<TrustedContact>> _trustedContacts =
      ValueNotifier<List<TrustedContact>>(_initialContacts());
  late final ValueNotifier<List<AppNotificationItem>> _notifications =
      ValueNotifier<List<AppNotificationItem>>(const []);

  static UserProfileState _defaultProfile() => const UserProfileState(
        displayName: 'User',
        accountHandle: '',
        sandboxBalance: 200.0,
      );

  static List<PaymentTransaction> _initialTransactions() => const [];

  static List<TrustedContact> _initialContacts() => const [];

  void _resetData() {
    _profile.value = _defaultProfile();
    _transactions.value = _initialTransactions();
    _trustedContacts.value = _initialContacts();
    _notifications.value = const [];
  }

  /// Resets in-memory mock data (useful for tests or logout cleanup).
  void reset() => _resetData();

  @override
  ValueListenable<UserProfileState> get profile => _profile;

  @override
  ValueListenable<List<PaymentTransaction>> get transactions => _transactions;

  @override
  ValueListenable<List<TrustedContact>> get trustedContacts => _trustedContacts;

  @override
  ValueListenable<List<AppNotificationItem>> get notifications =>
      _notifications;

  @override
  SafetyTip get todayTip => safetyTips.first;

  @override
  final List<SafetyTip> safetyTips = const [
    SafetyTip(
      id: 'tip-1',
      title: "Today's Safety Tip",
      message:
          'Never transfer money just because someone is creating urgency. Pause and verify before you pay.',
      category: 'Urgency Scams',
    ),
    SafetyTip(
      id: 'tip-2',
      title: 'Verify Caller Identity',
      message:
          'Banks, police, and utility teams never ask you to transfer money to a personal UPI ID to avoid account suspension.',
      category: 'Impersonation',
    ),
    SafetyTip(
      id: 'tip-3',
      title: 'Check Before Entering PIN',
      message:
          'Remember: you only enter your UPI PIN to send money, never to receive a refund, prize, or cashback.',
      category: 'PIN Safety',
    ),
  ];

  @override
  void configureUser(String? userLabel) {
    final trimmed = userLabel?.trim() ?? '';
    if (trimmed.isEmpty) {
      _profile.value = _defaultProfile();
      return;
    }

    // Derive a friendly display name when login passed an email/phone,
    // or use the full name directly when coming from signup.
    String displayName;
    if (trimmed.contains('@')) {
      final localPart = trimmed.split('@').first;
      final cleaned = localPart.replaceAll(RegExp(r'[._-]+'), ' ').trim();
      displayName = cleaned.isEmpty
          ? 'Lakshmi'
          : cleaned[0].toUpperCase() + cleaned.substring(1);
    } else if (RegExp(r'^[\d\s+\-()]+$').hasMatch(trimmed)) {
      displayName = 'Lakshmi';
    } else {
      displayName = trimmed;
    }

    _profile.value = _profile.value.copyWith(
      displayName: displayName,
      accountHandle: trimmed,
    );
  }

  @override
  void setProtectionEnabled(bool enabled) {
    _profile.value = _profile.value.copyWith(protectionEnabled: enabled);
  }

  @override
  void setUrgencyCheckEnabled(bool enabled) {
    _profile.value = _profile.value.copyWith(urgencyCheckEnabled: enabled);
  }

  @override
  void setTrustedContactAlertsEnabled(bool enabled) {
    _profile.value = _profile.value.copyWith(
      trustedContactAlertsEnabled: enabled,
    );
  }

  Future<WalletFetchResult> syncWalletFromSupabase() async {
    final res = await WalletService.fetchCurrentWallet();
    if (res.status == WalletFetchStatus.loaded && res.balance != null) {
      _profile.value = _profile.value.copyWith(sandboxBalance: res.balance);
    }
    return res;
  }

  Future<void> syncTransactionsFromSupabase() async {
    if (SupabaseService.instance.client?.auth.currentUser == null) return;
    final remote = await TransactionService.fetchTransactions();
    _transactions.value = remote;
  }

  @override
  void addSandboxTransaction(PaymentTransaction transaction) {
    _transactions.value = [transaction, ..._transactions.value];
    if (SupabaseService.instance.client?.auth.currentUser != null) {
      final dbStatus = transaction.isOnSafetyHold
          ? 'safety_hold'
          : (transaction.status == TransactionRiskStatus.cancelled
              ? 'cancelled'
              : 'simulated_success');
      TransactionService.recordTransaction(
        transaction: transaction,
        paymentSource: transaction.qrVerificationSummary != null ? 'qr' : 'manual',
        dbStatus: dbStatus,
      ).catchError((_) {});
    }
  }

  @override
  void addTrustedContact({
    required String name,
    required String phone,
    required String relationship,
  }) {
    final contact = TrustedContact(
      id: 'tc-${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      phone: phone.trim(),
      relationship: relationship.trim(),
    );
    _trustedContacts.value = [..._trustedContacts.value, contact];
  }

  @override
  void toggleTrustedContactAlert(String id, bool enabled) {
    _trustedContacts.value = [
      for (final contact in _trustedContacts.value)
        if (contact.id == id) contact.copyWith(notifyOnRisk: enabled) else contact,
    ];
  }
}
