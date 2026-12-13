-- public: the source database the ETL will read
CREATE TABLE IF NOT EXISTS public.wilaya (
  code       int PRIMARY KEY,
  name       text NOT NULL,
  latitude   numeric(8,5) NOT NULL,
  longitude  numeric(8,5) NOT NULL,
  elevation  int,
  population int
);

CREATE TABLE IF NOT EXISTS public.weather_code (
  code        int PRIMARY KEY,
  description text NOT NULL
);

CREATE TABLE IF NOT EXISTS public.weather_hourly (
  wilaya_code          int         NOT NULL REFERENCES public.wilaya,
  observed_at          timestamptz NOT NULL,
  temperature_c        real,
  humidity_pct         real,
  precipitation_mm     real,
  pressure_hpa         real,
  cloud_cover_pct      real,
  wind_speed_kmh       real,
  wind_direction_deg   real,
  solar_radiation_wm2  real,
  weather_code         int REFERENCES public.weather_code,
  PRIMARY KEY (wilaya_code, observed_at)
);

CREATE TABLE IF NOT EXISTS public.air_quality_hourly (
  wilaya_code      int         NOT NULL REFERENCES public.wilaya,
  observed_at      timestamptz NOT NULL,
  dust_ugm3        real,
  pm10_ugm3        real,
  pm2_5_ugm3       real,
  ozone_ugm3       real,
  no2_ugm3         real,
  uv_index         real,
  PRIMARY KEY (wilaya_code, observed_at)
);

-- when the row was last written: the ETL extracts only what changed since its last run
ALTER TABLE public.weather_hourly     ADD COLUMN IF NOT EXISTS loaded_at timestamptz NOT NULL DEFAULT now();
ALTER TABLE public.air_quality_hourly ADD COLUMN IF NOT EXISTS loaded_at timestamptz NOT NULL DEFAULT now();
