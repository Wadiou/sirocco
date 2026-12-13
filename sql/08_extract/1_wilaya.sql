-- full extraction, the table is small
INSERT INTO staging.wilaya (code, name, latitude, longitude, elevation, population)
SELECT code, name, latitude, longitude, elevation, population
FROM public.wilaya
WHERE true
ON CONFLICT (code) DO UPDATE SET
    name       = EXCLUDED.name,
    latitude   = EXCLUDED.latitude,
    longitude  = EXCLUDED.longitude,
    elevation  = EXCLUDED.elevation,
    population = EXCLUDED.population
