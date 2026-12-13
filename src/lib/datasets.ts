// What we ask each API for. The order does not matter, sql/05_load/*.sql reads by name.
// At most 10 variables per dataset, above that a request costs more.
import loadAir from "../../sql/05_load/2_load_air.sql";
import loadWeather from "../../sql/05_load/1_load_weather.sql";
import missingWeather from "../../sql/03_plan/1_missing_weather.sql";
import missingAir from "../../sql/03_plan/2_missing_air.sql";

/**
 * Everything that differs between the two datasets, so the rest of the code is shared.
 *
 * - `url`: the API endpoint
 * - `missing`: SQL that finds what is not loaded yet
 * - `load`: SQL that turns a stored answer into rows
 * - `variables`: what is asked from the API (at most 10, more costs extra)
 *
 * @example
 * datasets.air.url;              // "https://air-quality-api.open-meteo.com/v1/air-quality"
 * datasets.weather.variables[0]; // "temperature_2m"
 */
export const datasets = {
  weather: {
    url: "https://archive-api.open-meteo.com/v1/archive",
    missing: missingWeather,
    load: loadWeather,
    variables: [
      "temperature_2m",
      "relative_humidity_2m",
      "precipitation",
      "surface_pressure",
      "cloud_cover",
      "wind_speed_10m",
      "wind_direction_10m",
      "shortwave_radiation",
      "weather_code",
    ],
  },
  air: {
    url: "https://air-quality-api.open-meteo.com/v1/air-quality",
    missing: missingAir,
    load: loadAir,
    variables: ["dust", "pm10", "pm2_5", "ozone", "nitrogen_dioxide", "uv_index"],
  },
} as const;

/**
 * Name of a dataset: `"weather"` or `"air"`.
 */
export type Dataset = keyof typeof datasets;
