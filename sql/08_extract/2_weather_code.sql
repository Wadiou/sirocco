-- full extraction, the table is small
INSERT INTO staging.weather_code (code, description)
SELECT code, description
FROM public.weather_code
WHERE true
ON CONFLICT (code) DO UPDATE SET
    description = EXCLUDED.description
