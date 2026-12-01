# RewindPay Supabase Database

## 1. Tables

1. **`profiles`**: User profile details (`id` referencing `auth.users`, `full_name`, `email`, `phone_number`, timestamps). Passwords are managed by Supabase Auth.
2. **`recipients`**: User-saved payment recipients (`user_id`, `recipient_name`, `vpa`, `is_trusted`, `is_verified`), unique per `(user_id, vpa)`.
3. **`transactions`**: Simulated payment records (`user_id`, `recipient_id`, `recipient_name`, `recipient_vpa`, `amount`, `currency`, `payment_note`, `payment_source`, `status`, `risk_score`, `risk_level`, `safety_decision`).
4. **`risk_assessments`**: Pre-payment risk evaluations linked to `transactions` (`risk_score`, `risk_level`, `decision`, `triggered_signals`, `unavailable_signals`, `explanations`, `recommendations`, `analysis_version`).
5. **`trusted_contacts`**: User-configured trusted contacts for simulated fraud alerts (`contact_name`, `phone_number`, `relationship`, `notification_preference`, `is_active`).
6. **`merchant_registry`**: Registered merchant VPAs, codes, geo-tags, and QR signatures. Protected against client writes.
7. **`qr_scans`**: Scanned QR payloads, signature validation, merchant/location match flags, and `fraud_flags` (JSONB).
8. **`vendor_alerts`**: Alerts generated for merchants when QR fraud is detected (`generated`, `simulated`, `delivered`, `acknowledged`).
9. **`safety_holds`**: Critical-risk holds linked to `transactions` (`active`, `cancelled`, `released`, `resolved`).
10. **`user_behavior_stats`**: Aggregated behavioral metrics derived from real transaction history (`average_transaction_amount`, `median_transaction_amount`, `maximum_normal_transaction`, `transactions_count`, `average_daily_transactions`, `last_transaction_at`).

## 2. How to Apply the Migration

Because this migration has **not** been executed against your live Supabase database yet:

1. Open your Supabase project dashboard.
2. Go to **SQL Editor** → **New query**.
3. Copy the entire contents of `supabase/migrations/001_initial_schema.sql`.
4. Paste it into the SQL Editor and click **Run**.
5. Open **Table Editor** to confirm all 10 tables appear.

*(Alternatively, with Supabase CLI linked: `supabase db push`.)*

## 3. Row Level Security (RLS)

- RLS is enabled on all 10 tables.
- `profiles`, `recipients`, `transactions`, `risk_assessments`, `trusted_contacts`, `qr_scans`, `safety_holds`, and `user_behavior_stats` restrict access to `auth.uid() = user_id` (or `auth.uid() = id` for `profiles`).
- `merchant_registry` allows `SELECT` only for authenticated users where `is_active = true`; client inserts/updates/deletes are blocked.

## 4. Server-Side Only Tables / Operations

- `risk_assessments`, `safety_holds` (writes/resolutions), `vendor_alerts`, `merchant_registry` (writes), and `user_behavior_stats` (updates) are restricted to server-side Edge Functions using authenticated/service-role context so clients cannot forge risk scores or bypass holds.

## 5. Backend Functionality Not Yet Implemented

- Live banking/UPI payment execution (all payments remain simulated).
- Real SMS/WhatsApp delivery for Trusted Contact Alerts.
- Automated GPS/geolocator & on-device face-verification biometric integration.
