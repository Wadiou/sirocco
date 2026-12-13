-- which wilaya and quarter still miss hours of air quality? (one row = one request to make)
WITH input AS (
  SELECT :from_date::date AS first_day, :to_date::date AS last_day, :wilaya::nullable(int) AS wilaya
),
wanted AS (   -- every day each wilaya should have
  SELECT w.code AS wilaya_code, d::date AS day
  FROM input i
  CROSS JOIN public.wilaya w
  CROSS JOIN generate_series(i.first_day, i.last_day, interval '1 day') AS d
  WHERE i.wilaya IS NULL OR w.code = i.wilaya
),
loaded AS (   -- days that already have their 24 hours
  SELECT wilaya_code, (observed_at AT TIME ZONE 'UTC')::date AS day
  FROM public.air_quality_hourly
  GROUP BY 1, 2
  HAVING count(*) = 24
),
missing AS (
  SELECT wilaya_code,
         date_trunc('quarter', day)::date AS quarter,
         min(day) AS first_missing,
         max(day) AS last_missing
  FROM wanted
  WHERE NOT EXISTS (SELECT FROM loaded l WHERE l.wilaya_code = wanted.wilaya_code AND l.day = wanted.day)
  GROUP BY 1, 2
)
SELECT m.wilaya_code,
       w.name,
       w.latitude::text  AS latitude,
       w.longitude::text AS longitude,
       m.quarter::text   AS quarter,
       coalesce(m.first_missing, i.first_day)::text AS start_date,
       coalesce(m.last_missing, i.last_day)::text AS end_date
FROM missing m
JOIN public.wilaya w ON w.code = m.wilaya_code
CROSS JOIN input i
ORDER BY m.quarter, m.wilaya_code
