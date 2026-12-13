-- same as load_weather, for air quality
INSERT INTO public.air_quality_hourly
    (wilaya_code, observed_at, dust_ugm3, pm10_ugm3, pm2_5_ugm3, ozone_ugm3, no2_ugm3, uv_index)
SELECT r.wilaya_code,
       (t.time || 'Z')::timestamptz,
       (r.payload->'hourly'->'dust'            ->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'pm10'            ->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'pm2_5'           ->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'ozone'           ->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'nitrogen_dioxide'->>(t.i::int - 1))::real,
       (r.payload->'hourly'->'uv_index'        ->>(t.i::int - 1))::real
FROM collector.response r
CROSS JOIN LATERAL jsonb_array_elements_text(r.payload->'hourly'->'time') WITH ORDINALITY AS t(time, i)
WHERE r.id = :response_id::int
  AND coalesce(r.payload->'hourly'->'dust'->>(t.i::int - 1),
               r.payload->'hourly'->'pm10'->>(t.i::int - 1)) IS NOT NULL   -- skip empty hours
ON CONFLICT (wilaya_code, observed_at) DO UPDATE SET
    dust_ugm3  = EXCLUDED.dust_ugm3,
    pm10_ugm3  = EXCLUDED.pm10_ugm3,
    pm2_5_ugm3 = EXCLUDED.pm2_5_ugm3,
    ozone_ugm3 = EXCLUDED.ozone_ugm3,
    no2_ugm3   = EXCLUDED.no2_ugm3,
    uv_index   = EXCLUDED.uv_index,
    loaded_at  = now()
