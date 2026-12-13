INSERT INTO staging.weather_hourly (wilaya_code, observed_at, temperature_c, humidity_pct, precipitation_mm, pressure_hpa, cloud_cover_pct, wind_speed_kmh, wind_direction_deg, solar_radiation_wm2, weather_code, loaded_at)
SELECT wilaya_code, observed_at, temperature_c, humidity_pct, precipitation_mm, pressure_hpa, cloud_cover_pct, wind_speed_kmh, wind_direction_deg, solar_radiation_wm2, weather_code, loaded_at
FROM public.weather_hourly
-- incremental: only rows written since the newest one already copied
WHERE loaded_at > coalesce((SELECT max(loaded_at) FROM staging.weather_hourly), '-infinity')
ON CONFLICT (wilaya_code, observed_at) DO UPDATE SET
    temperature_c       = EXCLUDED.temperature_c,
    humidity_pct        = EXCLUDED.humidity_pct,
    precipitation_mm    = EXCLUDED.precipitation_mm,
    pressure_hpa        = EXCLUDED.pressure_hpa,
    cloud_cover_pct     = EXCLUDED.cloud_cover_pct,
    wind_speed_kmh      = EXCLUDED.wind_speed_kmh,
    wind_direction_deg  = EXCLUDED.wind_direction_deg,
    solar_radiation_wm2 = EXCLUDED.solar_radiation_wm2,
    weather_code        = EXCLUDED.weather_code,
    loaded_at           = EXCLUDED.loaded_at
