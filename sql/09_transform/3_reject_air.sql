-- same for air quality
WITH checked AS (
  SELECT wilaya_code, observed_at,
         CASE
           WHEN least(dust_ugm3, pm10_ugm3, pm2_5_ugm3, ozone_ugm3, no2_ugm3, uv_index) < 0 THEN 'negative value'
           WHEN pm2_5_ugm3 > pm10_ugm3 THEN 'PM2.5 larger than PM10'   -- PM2.5 is part of PM10
         END AS reason
  FROM staging.air_quality_hourly
),
removed AS (
  DELETE FROM staging.air_quality_hourly s
  USING checked c
  WHERE c.reason IS NOT NULL AND (s.wilaya_code, s.observed_at) = (c.wilaya_code, c.observed_at)
  RETURNING s.wilaya_code, s.observed_at, c.reason
)
INSERT INTO staging.rejected (source, wilaya_code, observed_at, reason)
SELECT 'air', wilaya_code, observed_at, reason
FROM removed
