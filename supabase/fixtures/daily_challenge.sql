insert into public.daily_challenge_schedule
    (date, level_id, waves, initial_coins, config_version, is_published)
values (
    (now() at time zone 'Asia/Shanghai')::date,
    1,
    '[{"mouse":4},{"mouse":6},{"mouse":8}]',
    220,
    1,
    true
)
on conflict (date) do nothing;
