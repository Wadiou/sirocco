-- warehouse: star schema. Grain of the fact table: one wilaya, one hour.
CREATE SCHEMA IF NOT EXISTS warehouse;

CREATE TABLE IF NOT EXISTS warehouse.dim_wilaya (
  wilaya_key      int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  wilaya_code     int  NOT NULL UNIQUE,
  name            text NOT NULL,
  latitude        numeric(8,5) NOT NULL,
  longitude       numeric(8,5) NOT NULL,
  elevation       int,
  population      int,
  climate_zone    text NOT NULL,   -- North | Highlands | Sahara
  population_band text NOT NULL
);

CREATE TABLE IF NOT EXISTS warehouse.dim_weather (
  weather_key  int GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  weather_code int  NOT NULL UNIQUE,   -- -1 = no weather for that hour
  description  text NOT NULL,
  category     text NOT NULL
);

CREATE TABLE IF NOT EXISTS warehouse.dim_date (
  date_key   int PRIMARY KEY,          -- 20250131
  full_date  date NOT NULL UNIQUE,
  year       int  NOT NULL,
  quarter    int  NOT NULL,
  month      int  NOT NULL,
  month_name text NOT NULL,
  day_name   text NOT NULL,
  is_weekend boolean NOT NULL,         -- Friday and Saturday
  season     text NOT NULL
);

CREATE TABLE IF NOT EXISTS warehouse.dim_time (
  time_key   int PRIMARY KEY,          -- the hour, 0 to 23
  label      text NOT NULL,
  day_period text NOT NULL
);

CREATE TABLE IF NOT EXISTS warehouse.fact_hourly (
  fact_key            bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  wilaya_key          int NOT NULL REFERENCES warehouse.dim_wilaya,
  date_key            int NOT NULL REFERENCES warehouse.dim_date,
  time_key            int NOT NULL REFERENCES warehouse.dim_time,
  weather_key         int NOT NULL REFERENCES warehouse.dim_weather,
  temperature_c       numeric(4,1),
  humidity_pct        smallint,
  precipitation_mm    numeric(6,2),
  pressure_hpa        numeric(6,1),
  cloud_cover_pct     smallint,
  wind_speed_kmh      numeric(5,1),
  wind_direction_deg  smallint,
  solar_radiation_wm2 numeric(6,1),
  dust_ugm3           numeric(7,1),
  pm10_ugm3           numeric(7,1),
  pm2_5_ugm3          numeric(7,1),
  ozone_ugm3          numeric(7,1),
  no2_ugm3            numeric(7,1),
  uv_index            numeric(4,2),
  is_dusty            int NOT NULL,   -- 1 when dust >= 100 µg/m³, so it can be summed
  is_hot              int NOT NULL,   -- 1 when temperature >= 35 °C
  is_rainy            int NOT NULL,   -- 1 when it rained
  UNIQUE (wilaya_key, date_key, time_key)
);

-- the star joined flat, for the dashboard
CREATE OR REPLACE VIEW warehouse.hourly_view AS
SELECT d.full_date, d.year, d.month, d.month_name, d.season, d.is_weekend,
       t.time_key AS hour, t.day_period,
       w.name AS wilaya, w.climate_zone, w.population_band, w.latitude, w.longitude,
       c.category AS weather, c.description AS weather_detail,
       f.temperature_c, f.humidity_pct, f.precipitation_mm, f.wind_speed_kmh, f.solar_radiation_wm2,
       f.dust_ugm3, f.pm10_ugm3, f.pm2_5_ugm3, f.ozone_ugm3, f.no2_ugm3, f.uv_index,
       f.is_dusty, f.is_hot, f.is_rainy
FROM warehouse.fact_hourly f
JOIN warehouse.dim_date d USING (date_key)
JOIN warehouse.dim_time t USING (time_key)
JOIN warehouse.dim_wilaya w USING (wilaya_key)
JOIN warehouse.dim_weather c USING (weather_key);
