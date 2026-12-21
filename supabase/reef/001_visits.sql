-- Visit counter for shawnzapps.com/reef/ (Shawn, Dec 19, 2026). Safe to re-run.
-- Daily totals only: no names, IP addresses, or visitor ids are stored.

create table if not exists reef_visits (
  day date not null,
  source text not null check (source in ('facebook', 'direct', 'other')),
  visits int not null default 0,
  new_visitors int not null default 0,
  primary key (day, source)
);
-- RLS on with no policies: the table is reachable only through the two functions below.
alter table reef_visits enable row level security;
revoke all on reef_visits from anon, authenticated;

create or replace function reef_hit(p_source text, p_new boolean)
returns void language sql security definer set search_path = '' as $$
  insert into public.reef_visits as v (day, source, visits, new_visitors)
  values ((now() at time zone 'America/Boise')::date,
          case when p_source in ('facebook', 'direct') then p_source else 'other' end,
          1, case when p_new then 1 else 0 end)
  on conflict (day, source) do update
    set visits = v.visits + 1, new_visitors = v.new_visitors + excluded.new_visitors;
$$;

create or replace function reef_stats()
returns table (day date, source text, visits int, new_visitors int)
language sql stable security definer set search_path = '' as $$
  select v.day, v.source, v.visits, v.new_visitors from public.reef_visits v order by v.day desc, v.source;
$$;

revoke execute on function reef_hit(text, boolean), reef_stats() from public;
grant execute on function reef_hit(text, boolean), reef_stats() to anon, authenticated;
