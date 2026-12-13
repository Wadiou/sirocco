INSERT INTO warehouse.dim_time (time_key, label, day_period)
SELECT h, lpad(h::text, 2, '0') || ':00',
       CASE WHEN h < 6 THEN 'Night' WHEN h < 12 THEN 'Morning' WHEN h < 18 THEN 'Afternoon' ELSE 'Evening' END
FROM generate_series(0, 23) AS h
ON CONFLICT (time_key) DO NOTHING
