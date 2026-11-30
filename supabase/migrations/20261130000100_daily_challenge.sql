create table public.daily_challenge_schedule (
    date date primary key,
    level_id smallint not null check (level_id between 1 and 6),
    waves jsonb not null check (jsonb_typeof(waves) = 'array' and waves <> '[]'::jsonb),
    initial_coins integer not null check (initial_coins >= 0),
    config_version integer not null check (config_version > 0),
    is_published boolean not null default false
);

alter table public.daily_challenge_schedule enable row level security;

revoke all on public.daily_challenge_schedule from anon, authenticated;
grant select on public.daily_challenge_schedule to anon, authenticated;

create policy published_daily_challenges
    on public.daily_challenge_schedule
    for select to anon, authenticated
    using (is_published);
