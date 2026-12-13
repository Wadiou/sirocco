-- staging: the data copied from public, then cleaned in place. public stays the source of truth.
CREATE SCHEMA IF NOT EXISTS staging;

-- same columns as the source
CREATE TABLE IF NOT EXISTS staging.wilaya (LIKE public.wilaya, PRIMARY KEY (code));
CREATE TABLE IF NOT EXISTS staging.weather_code (LIKE public.weather_code, PRIMARY KEY (code));
CREATE TABLE IF NOT EXISTS staging.weather_hourly (LIKE public.weather_hourly, PRIMARY KEY (wilaya_code, observed_at));
CREATE TABLE IF NOT EXISTS staging.air_quality_hourly (LIKE public.air_quality_hourly, PRIMARY KEY (wilaya_code, observed_at));

-- nothing is dropped silently: rows that fail a check are moved here with the reason
CREATE TABLE IF NOT EXISTS staging.rejected (
  source      text        NOT NULL,   -- weather | air
  wilaya_code int         NOT NULL,
  observed_at timestamptz NOT NULL,
  reason      text        NOT NULL,
  PRIMARY KEY (source, wilaya_code, observed_at)
);
