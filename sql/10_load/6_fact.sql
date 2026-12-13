-- weather and air of the same wilaya and hour become one fact row, in Algerian time
INSERT INTO warehouse.fact_hourly
    (wilaya_key, date_key, time_key, weather_key,
     temperature_c, humidity_pct, precipitation_mm, pressure_hpa, cloud_cover_pct,
     wind_speed_kmh, wind_direction_deg, solar_radiation_wm2,
     dust_ugm3, pm10_ugm3, pm2_5_ugm3, ozone_ugm3, no2_ugm3, uv_index,
     is_dusty, is_hot, is_rainy)
SELECT dw.wilaya_key,
       to_char(local_time, 'YYYYMMDD')::int,
       extract(hour FROM local_time),
       c.weather_key,
       w.temperature_c, w.humidity_pct, w.precipitation_mm, w.pressure_hpa, w.cloud_cover_pct,
       w.wind_speed_kmh, w.wind_direction_deg, w.solar_radiation_wm2,
       a.dust_ugm3, a.pm10_ugm3, a.pm2_5_ugm3, a.ozone_ugm3, a.no2_ugm3, a.uv_index,
       (coalesce(a.dust_ugm3, 0) >= 100)::int,
       (coalesce(w.temperature_c, 0) >= 35)::int,
       (coalesce(w.precipitation_mm, 0) > 0)::int
FROM staging.weather_hourly w
FULL JOIN staging.air_quality_hourly a USING (wilaya_code, observed_at)   -- keep hours that have only one of the two
CROSS JOIN LATERAL (SELECT observed_at AT TIME ZONE 'Africa/Algiers' AS local_time) z
JOIN warehouse.dim_wilaya dw USING (wilaya_code)
JOIN warehouse.dim_weather c ON c.weather_code = coalesce(w.weather_code, -1)
