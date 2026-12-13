-- a rejected row that was copied again gets a new chance
DELETE FROM staging.rejected r
WHERE (r.source = 'weather' AND EXISTS (SELECT FROM staging.weather_hourly s WHERE (s.wilaya_code, s.observed_at) = (r.wilaya_code, r.observed_at)))
   OR (r.source = 'air' AND EXISTS (SELECT FROM staging.air_quality_hourly s WHERE (s.wilaya_code, s.observed_at) = (r.wilaya_code, r.observed_at)))
