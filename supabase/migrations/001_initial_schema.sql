-- RewindPay Complete PostgreSQL Schema & Row Level Security (RLS)

create extension if not exists "pgcrypto";

-- A. profiles
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text not null default '',
  email text not null default '',
  phone_number text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- B. recipients
create table if not exists public.recipients (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  recipient_name text not null,
  vpa text not null,
  is_trusted boolean not null default false,
  is_verified boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, vpa)
);

-- C. transactions
create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  recipient_id uuid references public.recipients(id) on delete set null,
  recipient_name text not null,
  recipient_vpa text not null,
  amount numeric(12, 2) not null check (amount > 0),
  currency text not null default 'INR',
  payment_note text not null default '',
  payment_source text not null check (payment_source in ('manual', 'qr')),
  status text not null check (status in (
    'initiated',
    'analyzing',
    'pending_confirmation',
    'simulated_success',
    'simulated_failed',
    'cancelled',
    'safety_hold'
  )),
  risk_score integer check (risk_score >= 0 and risk_score <= 100),
  risk_level text check (risk_level in ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
  safety_decision text check (safety_decision in ('ALLOW', 'WARN_AND_CONFIRM', 'PAUSE_AND_REVIEW', 'SAFETY_HOLD')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- D. risk_assessments
create table if not exists public.risk_assessments (
  id uuid primary key default gen_random_uuid(),
  transaction_id uuid not null references public.transactions(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  risk_score integer not null check (risk_score >= 0 and risk_score <= 100),
  risk_level text not null check (risk_level in ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
  decision text not null check (decision in ('ALLOW', 'WARN_AND_CONFIRM', 'PAUSE_AND_REVIEW', 'SAFETY_HOLD')),
  triggered_signals jsonb not null default '[]'::jsonb,
  unavailable_signals jsonb not null default '[]'::jsonb,
  explanations jsonb not null default '[]'::jsonb,
  recommendations jsonb not null default '[]'::jsonb,
  analysis_version text not null default '1.0.0',
  created_at timestamptz not null default now()
);

-- E. trusted_contacts
create table if not exists public.trusted_contacts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  contact_name text not null,
  phone_number text not null,
  relationship text not null default 'Family',
  notification_preference text not null default 'simulated_alert',
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

-- F. merchant_registry
create table if not exists public.merchant_registry (
  id uuid primary key default gen_random_uuid(),
  merchant_name text not null,
  vpa text not null unique,
  merchant_code text not null,
  latitude double precision,
  longitude double precision,
  geo_tag text,
  qr_signature text,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- G. qr_scans
create table if not exists public.qr_scans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  transaction_id uuid references public.transactions(id) on delete set null,
  scanned_vpa text not null,
  scanned_name text not null default '',
  merchant_code text,
  scanned_geo_tag text,
  signature text,
  signature_valid boolean,
  merchant_match boolean,
  location_match boolean,
  fraud_detected boolean not null default false,
  fraud_flags jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);

-- H. vendor_alerts
create table if not exists public.vendor_alerts (
  id uuid primary key default gen_random_uuid(),
  merchant_id uuid references public.merchant_registry(id) on delete set null,
  merchant_vpa text not null,
  alert_type text not null,
  alert_message text not null,
  qr_scan_id uuid references public.qr_scans(id) on delete set null,
  status text not null check (status in ('generated', 'simulated', 'delivered', 'acknowledged')),
  created_at timestamptz not null default now()
);

-- I. safety_holds
create table if not exists public.safety_holds (
  id uuid primary key default gen_random_uuid(),
  transaction_id uuid not null references public.transactions(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  risk_score integer not null check (risk_score >= 0 and risk_score <= 100),
  hold_reason text not null,
  triggered_signals jsonb not null default '[]'::jsonb,
  status text not null check (status in ('active', 'cancelled', 'released', 'resolved')),
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  resolution_reason text
);

-- J. user_behavior_stats
create table if not exists public.user_behavior_stats (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  average_transaction_amount numeric(12, 2) not null default 0,
  median_transaction_amount numeric(12, 2) not null default 0,
  maximum_normal_transaction numeric(12, 2) not null default 0,
  transactions_count integer not null default 0,
  average_daily_transactions numeric(8, 2) not null default 0,
  last_transaction_at timestamptz,
  updated_at timestamptz not null default now()
);

-- Indexes
create index if not exists idx_recipients_user_id on public.recipients(user_id);
create index if not exists idx_transactions_user_created on public.transactions(user_id, created_at desc);
create index if not exists idx_transactions_status on public.transactions(status);
create index if not exists idx_risk_assessments_tx on public.risk_assessments(transaction_id);
create index if not exists idx_trusted_contacts_user on public.trusted_contacts(user_id);
create index if not exists idx_merchant_registry_vpa on public.merchant_registry(vpa);
create index if not exists idx_qr_scans_user on public.qr_scans(user_id, created_at desc);
create index if not exists idx_safety_holds_user_status on public.safety_holds(user_id, status);

-- Enable Row Level Security (RLS)
alter table public.profiles enable row level security;
alter table public.recipients enable row level security;
alter table public.transactions enable row level security;
alter table public.risk_assessments enable row level security;
alter table public.trusted_contacts enable row level security;
alter table public.merchant_registry enable row level security;
alter table public.qr_scans enable row level security;
alter table public.vendor_alerts enable row level security;
alter table public.safety_holds enable row level security;
alter table public.user_behavior_stats enable row level security;

-- RLS Policies
create policy "Users can read own profile" on public.profiles for select using (auth.uid() = id);
create policy "Users can update own profile" on public.profiles for update using (auth.uid() = id);
create policy "Users can insert own profile" on public.profiles for insert with check (auth.uid() = id);

create policy "Users manage own recipients" on public.recipients
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Users read own transactions" on public.transactions
  for select using (auth.uid() = user_id);
create policy "Users insert own transactions" on public.transactions
  for insert with check (auth.uid() = user_id);

create policy "Users read own risk assessments" on public.risk_assessments
  for select using (auth.uid() = user_id);

create policy "Users manage own trusted contacts" on public.trusted_contacts
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Authenticated users can read active merchants" on public.merchant_registry
  for select using (auth.role() = 'authenticated' and is_active = true);

create policy "Users manage own qr scans" on public.qr_scans
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create policy "Users manage own safety holds" on public.safety_holds
  for select using (auth.uid() = user_id);

create policy "Users read own behavior stats" on public.user_behavior_stats
  for select using (auth.uid() = user_id);
