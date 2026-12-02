-- Secure registered-recipient lookup RPC (privacy-preserving, excludes self)
create or replace function public.lookup_registered_recipient(p_query text)
returns table (
  recipient_id uuid,
  full_name text,
  masked_identifier text
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_caller uuid := auth.uid();
  v_q text := trim(coalesce(p_query, ''));
begin
  if v_caller is null then
    raise exception 'Authentication required';
  end if;

  if length(v_q) < 2 then
    return;
  end if;

  return query
  select
    p.id as recipient_id,
    p.full_name,
    case
      when p.email is not null and position('@' in p.email) > 1 then
        left(p.email, 1) || '***' || substring(p.email from position('@' in p.email))
      when p.phone_number is not null and length(p.phone_number) >= 4 then
        repeat('*', greatest(0, length(p.phone_number) - 4)) || right(p.phone_number, 4)
      else
        'Registered User'
    end as masked_identifier
  from public.profiles p
  where p.id <> v_caller
    and (
      lower(p.email) = lower(v_q)
      or lower(coalesce(p.phone_number, '')) = lower(v_q)
      or lower(p.full_name) = lower(v_q)
    )
  limit 5;
end;
$$;

revoke all on function public.lookup_registered_recipient(text) from public;
grant execute on function public.lookup_registered_recipient(text) to authenticated;
