-- every day between the first and last hour loaded
INSERT INTO warehouse.dim_date (date_key, full_date, year, quarter, month, month_name, day_name, is_weekend, season)
SELECT to_char(d, 'YYYYMMDD')::int, d::date,
       extract(year FROM d), extract(quarter FROM d), extract(month FROM d),
       to_char(d, 'FMMonth'), to_char(d, 'FMDay'),
       extract(isodow FROM d) IN (5, 6),
       CASE
         WHEN extract(month FROM d) IN (12, 1, 2) THEN 'Winter'
         WHEN extract(month FROM d) IN (3, 4, 5) THEN 'Spring'
         WHEN extract(month FROM d) IN (6, 7, 8) THEN 'Summer'
         ELSE 'Autumn'
       END
FROM (
  SELECT min(observed_at AT TIME ZONE 'Africa/Algiers')::date AS first_day,
         max(observed_at AT TIME ZONE 'Africa/Algiers')::date AS last_day
  FROM (SELECT observed_at FROM staging.weather_hourly UNION ALL SELECT observed_at FROM staging.air_quality_hourly) hours
) bounds
CROSS JOIN generate_series(bounds.first_day, bounds.last_day, interval '1 day') AS d
ON CONFLICT (date_key) DO NOTHING
