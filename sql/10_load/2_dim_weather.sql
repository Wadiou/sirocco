INSERT INTO warehouse.dim_weather (weather_code, description, category)
SELECT code, description,
       CASE
         WHEN code IN (0, 1) THEN 'Clear'
         WHEN code IN (2, 3) THEN 'Cloudy'
         WHEN code IN (45, 48) THEN 'Fog'
         WHEN code BETWEEN 51 AND 57 THEN 'Drizzle'
         WHEN code BETWEEN 61 AND 67 OR code BETWEEN 80 AND 82 THEN 'Rain'
         WHEN code BETWEEN 71 AND 77 OR code IN (85, 86) THEN 'Snow'
         ELSE 'Thunderstorm'
       END
FROM staging.weather_code
UNION ALL
SELECT -1, 'No weather data', 'Unknown'   -- so every fact has a weather key
ON CONFLICT (weather_code) DO UPDATE SET description = EXCLUDED.description, category = EXCLUDED.category
