alter table public.rsvps add column first_opened_at timestamptz;
-- A private invitation token authorizes only a first-open timestamp.
create or replace function public.mark_invite_opened(p_token text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_token is null
     or p_token !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  then
    return;
  end if;
  update public.rsvps
  set first_opened_at = now()
  where invite_token = p_token::uuid
    and source = 'personalized'
    and first_opened_at is null;
end;
$$;
revoke all on function public.mark_invite_opened(text) from public, anon, authenticated;
grant execute on function public.mark_invite_opened(text) to anon;

create or replace view public.organizer_rsvp_status
with (security_invoker = true)
as
select
  family_label,
  planning_status,
  expected_email,
  expected_phone,
  response_name,
  response_email,
  response_phone,
  case
    when responded_at is null and first_opened_at is null then 'Not opened'
    when responded_at is null then 'Opened — awaiting RSVP'
    when attending then 'Attending'
    else 'Declined'
  end as rsvp_status,
  party_size,
  dietary_notes,
  message,
  email_opt_in,
  sms_opt_in,
  responded_at,
  updated_at,
  first_opened_at
from public.rsvps
order by coalesce(family_label, response_name);

revoke all on table public.organizer_rsvp_status from public, anon, authenticated;
