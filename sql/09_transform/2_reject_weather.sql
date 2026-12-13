-- invalid values: move the row out of staging, with the first rule it breaks
WITH checked AS (
  SELECT wilaya_code, observed_at,
         CASE
           WHEN temperature_c NOT BETWEEN -30 AND 60       THEN 'temperature out of range'
           WHEN humidity_pct NOT BETWEEN 0 AND 100         THEN 'humidity out of range'
           WHEN precipitation_mm < 0                       THEN 'negative precipitation'
           WHEN pressure_hpa NOT BETWEEN 500 AND 1100      THEN 'pressure out of range'
           WHEN cloud_cover_pct NOT BETWEEN 0 AND 100      THEN 'cloud cover out of range'
           WHEN wind_speed_kmh < 0                         THEN 'negative wind speed'
           WHEN wind_direction_deg NOT BETWEEN 0 AND 360   THEN 'wind direction out of range'
           WHEN solar_radiation_wm2 < 0                    THEN 'negative radiation'
         END AS reason
  FROM staging.weather_hourly
),
removed AS (
  DELETE FROM staging.weather_hourly s
  USING checked c
  WHERE c.reason IS NOT NULL AND (s.wilaya_code, s.observed_at) = (c.wilaya_code, c.observed_at)
  RETURNING s.wilaya_code, s.observed_at, c.reason
)
INSERT INTO staging.rejected (source, wilaya_code, observed_at, reason)
SELECT 'weather', wilaya_code, observed_at, reason
FROM removed
