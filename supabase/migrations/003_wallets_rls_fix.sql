-- Ensure RLS policies exist on public.wallets so authenticated users
-- can read their own wallet balance and create/update their own wallet.

alter table if exists public.wallets enable row level security;

drop policy if exists "Users read own wallet" on public.wallets;
create policy "Users read own wallet" on public.wallets
  for select using (auth.uid() = user_id);

drop policy if exists "Users insert own wallet" on public.wallets;
create policy "Users insert own wallet" on public.wallets
  for insert with check (auth.uid() = user_id);

drop policy if exists "Users update own wallet" on public.wallets;
create policy "Users update own wallet" on public.wallets
  for update using (auth.uid() = user_id) with check (auth.uid() = user_id);
