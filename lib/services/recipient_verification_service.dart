import '../core/services/supabase_service.dart';

enum RecipientLookupStatus {
  idle,
  searching,
  verified,
  multipleMatches,
  notFound,
  error,
}

class VerifiedRecipient {
  const VerifiedRecipient({
    required this.userId,
    required this.fullName,
    required this.maskedIdentifier,
  });

  final String userId;
  final String fullName;
  final String maskedIdentifier;
}

class RecipientLookupResult {
  const RecipientLookupResult({
    required this.status,
    this.matches = const [],
    this.errorMessage,
  });

  final RecipientLookupStatus status;
  final List<VerifiedRecipient> matches;
  final String? errorMessage;
}

/// Verifies recipients against registered RewindPay users in Supabase (`profiles`).
class RecipientVerificationService {
  const RecipientVerificationService._();

  static Future<RecipientLookupResult> lookup(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      return const RecipientLookupResult(status: RecipientLookupStatus.idle);
    }

    final client = SupabaseService.instance.client;
    if (client == null || client.auth.currentUser == null) {
      return const RecipientLookupResult(
        status: RecipientLookupStatus.error,
        errorMessage: 'Unable to verify recipient. Please sign in and try again.',
      );
    }

    try {
      final rows = await client.rpc(
        'lookup_registered_recipient',
        params: {'p_query': trimmed},
      );

      final list = (rows as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(
            (r) => VerifiedRecipient(
              userId: r['recipient_id'].toString(),
              fullName: (r['full_name'] ?? '').toString(),
              maskedIdentifier: (r['masked_identifier'] ?? '').toString(),
            ),
          )
          .toList(growable: false);

      if (list.isEmpty) {
        return const RecipientLookupResult(
          status: RecipientLookupStatus.notFound,
        );
      }

      if (list.length == 1) {
        return RecipientLookupResult(
          status: RecipientLookupStatus.verified,
          matches: list,
        );
      }

      return RecipientLookupResult(
        status: RecipientLookupStatus.multipleMatches,
        matches: list,
      );
    } catch (_) {
      return const RecipientLookupResult(
        status: RecipientLookupStatus.error,
        errorMessage: 'Unable to verify recipient. Please try again.',
      );
    }
  }
}
