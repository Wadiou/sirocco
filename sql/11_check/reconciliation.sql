-- rows in = rows kept + rows rejected, and one fact per wilaya and hour
SELECT 'weather: source = staging + rejected' AS check_name,
       (SELECT count(*) FROM public.weather_hourly) AS expected,
       (SELECT count(*) FROM staging.weather_hourly)
         + (SELECT count(*) FROM staging.rejected WHERE source = 'weather') AS actual
UNION ALL
SELECT 'air: source = staging + rejected',
       (SELECT count(*) FROM public.air_quality_hourly),
       (SELECT count(*) FROM staging.air_quality_hourly) + (SELECT count(*) FROM staging.rejected WHERE source = 'air')
UNION ALL
SELECT 'one fact per wilaya and hour',
       (SELECT count(*) FROM (SELECT wilaya_code, observed_at FROM staging.weather_hourly
                              UNION SELECT wilaya_code, observed_at FROM staging.air_quality_hourly) hours),
       (SELECT count(*) FROM warehouse.fact_hourly)
