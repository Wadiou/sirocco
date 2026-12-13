INSERT INTO staging.air_quality_hourly (wilaya_code, observed_at, dust_ugm3, pm10_ugm3, pm2_5_ugm3, ozone_ugm3, no2_ugm3, uv_index, loaded_at)
SELECT wilaya_code, observed_at, dust_ugm3, pm10_ugm3, pm2_5_ugm3, ozone_ugm3, no2_ugm3, uv_index, loaded_at
FROM public.air_quality_hourly
-- incremental: only rows written since the newest one already copied
WHERE loaded_at > coalesce((SELECT max(loaded_at) FROM staging.air_quality_hourly), '-infinity')
ON CONFLICT (wilaya_code, observed_at) DO UPDATE SET
    dust_ugm3  = EXCLUDED.dust_ugm3,
    pm10_ugm3  = EXCLUDED.pm10_ugm3,
    pm2_5_ugm3 = EXCLUDED.pm2_5_ugm3,
    ozone_ugm3 = EXCLUDED.ozone_ugm3,
    no2_ugm3   = EXCLUDED.no2_ugm3,
    uv_index   = EXCLUDED.uv_index,
    loaded_at  = EXCLUDED.loaded_at
