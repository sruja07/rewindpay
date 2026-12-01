-- RewindPay: automatically create a public.profiles row for every new auth user.
--
-- Why a trigger:
--   The project has email confirmation ENABLED (mailer_autoconfirm = false).
--   At signup time Supabase Auth returns a user but NO session, so the Flutter
--   client cannot insert into public.profiles (RLS `auth.uid() = id` is null).
--   A SECURITY DEFINER trigger runs with the privileges of the function owner
--   and creates the profile regardless of any client session. This is the
--   recommended Supabase pattern and avoids duplicate profiles.
--
-- This migration is non-destructive: it only creates a function + trigger and
-- never drops tables, columns, policies, or existing rows.

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, email, phone_number)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    coalesce(new.email, ''),
    nullif(new.raw_user_meta_data ->> 'phone_number', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Optional, safe backfill for pre-existing auth users that have no profile yet.
-- Creates real profiles only (no dummy data); existing profiles are untouched.
insert into public.profiles (id, full_name, email, phone_number)
select
  u.id,
  coalesce(u.raw_user_meta_data ->> 'full_name', ''),
  coalesce(u.email, ''),
  nullif(u.raw_user_meta_data ->> 'phone_number', '')
from auth.users u
left join public.profiles p on p.id = u.id
where p.id is null
on conflict (id) do nothing;