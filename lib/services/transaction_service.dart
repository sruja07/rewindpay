import '../core/services/supabase_service.dart';
import '../models/dashboard_models.dart';

/// Persists and retrieves authenticated user transactions from `public.transactions`.
class TransactionService {
  const TransactionService._();

  static Future<List<PaymentTransaction>> fetchTransactions({
    int limit = 50,
  }) async {
    final client = SupabaseService.instance.client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      return const [];
    }

    final rows = await client
        .from('transactions')
        .select()
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(limit);

    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(_fromRow)
        .toList(growable: false);
  }

  static Future<void> recordTransaction({
    required PaymentTransaction transaction,
    required String paymentSource,
    required String dbStatus,
    String? safetyDecision,
  }) async {
    final client = SupabaseService.instance.client;
    final user = client?.auth.currentUser;
    if (client == null || user == null) {
      throw StateError('User must be authenticated to persist transactions.');
    }

    await client.from('transactions').insert({
      'user_id': user.id,
      'recipient_name': transaction.recipient,
      'recipient_vpa': transaction.upiId,
      'amount': transaction.amountInr,
      'currency': 'INR',
      'payment_note': transaction.purpose,
      'payment_source': paymentSource,
      'status': dbStatus,
      'risk_score': transaction.riskScore,
      'risk_level': transaction.riskCategory?.replaceAll(' RISK', ''),
      'safety_decision': safetyDecision,
    });
  }

  static PaymentTransaction _fromRow(Map<String, dynamic> row) {
    final statusStr = (row['status'] ?? '').toString();
    final riskLevel = (row['risk_level'] ?? '').toString();
    final createdAt = DateTime.tryParse((row['created_at'] ?? '').toString());

    final mappedStatus = switch (statusStr) {
      'simulated_success' =>
        riskLevel == 'LOW'
            ? TransactionRiskStatus.safe
            : TransactionRiskStatus.reviewed,
      'safety_hold' || 'cancelled' => TransactionRiskStatus.cancelled,
      _ => TransactionRiskStatus.reviewed,
    };

    return PaymentTransaction(
      id: row['id'].toString(),
      recipient: (row['recipient_name'] ?? '').toString(),
      upiId: (row['recipient_vpa'] ?? '').toString(),
      amountInr: (row['amount'] as num?)?.round() ?? 0,
      dateLabel: createdAt != null
          ? '${createdAt.day}/${createdAt.month}/${createdAt.year}'
          : 'Just now',
      purpose: (row['payment_note'] ?? '').toString(),
      status: mappedStatus,
      timestamp: createdAt,
      riskScore: (row['risk_score'] as num?)?.toInt(),
      riskCategory: riskLevel.isNotEmpty ? '$riskLevel RISK' : null,
      safetyActionTaken: statusStr,
      isOnSafetyHold: statusStr == 'safety_hold',
    );
  }
}
