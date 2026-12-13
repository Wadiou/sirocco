-- collector: every raw API answer is kept, so tables can be rebuilt without calling the API again
CREATE SCHEMA IF NOT EXISTS collector;

CREATE TABLE IF NOT EXISTS collector.response (
  id          int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  dataset     text NOT NULL,                        -- weather | air
  wilaya_code int  NOT NULL REFERENCES public.wilaya,
  fetched_at  timestamptz NOT NULL DEFAULT now(),
  payload     jsonb NOT NULL
);
