import '../core/services/supabase_service.dart';

enum WalletFetchStatus {
  loaded,
  missing,
  unauthenticated,
  error,
}

class WalletFetchResult {
  const WalletFetchResult({
    required this.status,
    this.balance,
    this.currency = 'INR',
    this.errorMessage,
  });

  final WalletFetchStatus status;
  final double? balance;
  final String currency;
  final String? errorMessage;
}

/// Centralized service for fetching the authenticated user's wallet from `public.wallets`.
class WalletService {
  const WalletService._();

  static Future<WalletFetchResult> fetchCurrentWallet() async {
    final client = SupabaseService.instance.client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      return const WalletFetchResult(
        status: WalletFetchStatus.unauthenticated,
        errorMessage: 'Sign in to view your wallet balance.',
      );
    }

    try {
      final row = await client
          .from('wallets')
          .select('balance, currency')
          .eq('user_id', user.id)
          .maybeSingle();

      if (row == null) {
        return const WalletFetchResult(
          status: WalletFetchStatus.missing,
          errorMessage: 'No wallet record found for this account.',
        );
      }

      final balance = (row['balance'] as num?)?.toDouble();
      final currency = (row['currency'] ?? 'INR').toString();
      if (balance == null) {
        return const WalletFetchResult(
          status: WalletFetchStatus.error,
          errorMessage: 'Invalid wallet balance format.',
        );
      }

      return WalletFetchResult(
        status: WalletFetchStatus.loaded,
        balance: balance,
        currency: currency,
      );
    } catch (e) {
      return WalletFetchResult(
        status: WalletFetchStatus.error,
        errorMessage: 'Unable to load wallet balance: $e',
      );
    }
  }

  /// Adds [amount] INR to the authenticated user's `public.wallets` record.
  static Future<WalletFetchResult> addFunds(double amount) async {
    if (amount <= 0) {
      return const WalletFetchResult(
        status: WalletFetchStatus.error,
        errorMessage: 'Amount must be greater than zero.',
      );
    }

    final client = SupabaseService.instance.client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      return const WalletFetchResult(
        status: WalletFetchStatus.unauthenticated,
        errorMessage: 'Sign in to add funds to your wallet.',
      );
    }

    try {
      final current = await fetchCurrentWallet();
      final newBalance = (current.balance ?? 0.0) + amount;
      await client.from('wallets').upsert({
        'user_id': user.id,
        'balance': newBalance,
        'currency': 'INR',
      }, onConflict: 'user_id');

      return WalletFetchResult(
        status: WalletFetchStatus.loaded,
        balance: newBalance,
        currency: 'INR',
      );
    } catch (e) {
      return WalletFetchResult(
        status: WalletFetchStatus.error,
        errorMessage: 'Unable to add funds: $e',
      );
    }
  }
}
