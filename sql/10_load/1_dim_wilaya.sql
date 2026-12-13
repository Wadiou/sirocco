-- dimensions first. Changed attributes are overwritten (SCD type 1), keys stay the same.
INSERT INTO warehouse.dim_wilaya
    (wilaya_code, name, latitude, longitude, elevation, population, climate_zone, population_band)
SELECT code, trim(name), latitude, longitude, elevation, population,
       CASE WHEN latitude < 34 THEN 'Sahara' WHEN elevation >= 600 THEN 'Highlands' ELSE 'North' END,
       CASE
         WHEN population IS NULL THEN 'Unknown'
         WHEN population >= 200000 THEN 'Large'
         WHEN population >= 80000 THEN 'Medium'
         ELSE 'Small'
       END
FROM staging.wilaya
ON CONFLICT (wilaya_code) DO UPDATE SET
    name = EXCLUDED.name, latitude = EXCLUDED.latitude, longitude = EXCLUDED.longitude,
    elevation = EXCLUDED.elevation, population = EXCLUDED.population,
    climate_zone = EXCLUDED.climate_zone, population_band = EXCLUDED.population_band
