-- keep the raw API answer
INSERT INTO collector.response (dataset, wilaya_code, payload)
VALUES (:dataset::text, :wilaya_code::int, :payload::jsonb)
RETURNING id
