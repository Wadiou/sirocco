-- turn one stored answer (parallel arrays) into one row per hour
-- upsert: loading the same data twice never duplicates a row
INSERT INTO public.weather_hourly
    (wilaya_code, observed_at, temperature_c, humidity_pct, precipitation_mm, pressure_hpa,
     cloud_cover_pct, wind_speed_kmh, wind_direction_deg, solar_radiation_wm2, weather_code)
SELECT r.wilaya_code,
       (t.time || 'Z')::timestamptz,
       (r.payload->'hourly'->'temperature_2m'      ->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'relative_humidity_2m'->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'precipitation'       ->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'surface_pressure'    ->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'cloud_cover'         ->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'wind_speed_10m'      ->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'wind_direction_10m'  ->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'shortwave_radiation' ->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'weather_code'        ->>(t.i::int - 1))::numeric::int
FROM collector.response r
CROSS JOIN LATERAL jsonb_array_elements_text(r.payload->'hourly'->'time') WITH ORDINALITY AS t(time, i)
WHERE r.id = :response_id::int
  AND r.payload->'hourly'->'temperature_2m'->>(t.i::int - 1) IS NOT NULL   -- skip empty hours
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
    loaded_at           = now()
