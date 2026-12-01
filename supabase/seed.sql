-- Seed data for RewindPay development/demo merchant registry
insert into public.merchant_registry (
  merchant_name,
  vpa,
  merchant_code,
  latitude,
  longitude,
  geo_tag,
  qr_signature,
  is_active
) values
(
  'FreshMart Groceries',
  'freshmart@okaxis',
  'MCH-FM-001',
  12.9716,
  77.5946,
  'BLR-IND-001',
  'sha256:demo-freshmart-signature',
  true
),
(
  'Cafe Aroma',
  'cafearoma@ybl',
  'MCH-CA-002',
  12.9784,
  77.6408,
  'BLR-IND-002',
  'sha256:demo-cafearoma-signature',
  true
)
on conflict (vpa) do nothing;
