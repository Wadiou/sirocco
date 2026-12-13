SELECT 'weather_hourly' AS table_name, count(*)::int AS rows, count(DISTINCT wilaya_code)::int AS wilayas,
       min(observed_at)::date::text AS first_day, max(observed_at)::date::text AS last_day
FROM public.weather_hourly
UNION ALL
SELECT 'air_quality_hourly', count(*)::int, count(DISTINCT wilaya_code)::int,
       min(observed_at)::date::text, max(observed_at)::date::text
FROM public.air_quality_hourly
