/**
 * Step 4: extract into staging, clean, load the warehouse. One SQL file per operation.
 * All in one transaction: the dashboard never sees a half loaded warehouse.
 * The transaction reads one snapshot, so a backfill running at the same time cannot upset the checks.
 * Safe to run again after every backfill or sync.
 *
 * @example
 * bun run etl
 * // extract weather        0.2s
 * // ...
 * // load fact              1.4s
 * // and a table of checks, where `expected` equals `actual`
 */
import copyWilaya from "../../sql/08_extract/1_wilaya.sql";
import copyWeatherCode from "../../sql/08_extract/2_weather_code.sql";
import copyWeather from "../../sql/08_extract/3_weather.sql";
import copyAir from "../../sql/08_extract/4_air.sql";
import forgetFixed from "../../sql/09_transform/1_forget_fixed.sql";
import rejectWeather from "../../sql/09_transform/2_reject_weather.sql";
import rejectAir from "../../sql/09_transform/3_reject_air.sql";
import dimWilaya from "../../sql/10_load/1_dim_wilaya.sql";
import dimWeather from "../../sql/10_load/2_dim_weather.sql";
import dimDate from "../../sql/10_load/3_dim_date.sql";
import dimTime from "../../sql/10_load/4_dim_time.sql";
import clearFact from "../../sql/10_load/5_clear_fact.sql";
import fact from "../../sql/10_load/6_fact.sql";
import reconciliation from "../../sql/11_check/reconciliation.sql";
import { db } from "../lib/db";

// the order matters: extract, transform, then dimensions before the fact
const steps = [
  ["extract wilaya", copyWilaya],
  ["extract weather codes", copyWeatherCode],
  ["extract weather", copyWeather],
  ["extract air", copyAir],
  ["transform: forget fixed", forgetFixed],
  ["transform: reject weather", rejectWeather],
  ["transform: reject air", rejectAir],
  ["load dim_wilaya", dimWilaya],
  ["load dim_weather", dimWeather],
  ["load dim_date", dimDate],
  ["load dim_time", dimTime],
  ["load: clear fact", clearFact],
  ["load fact", fact],
] as const;

const checks = await db.begin("isolation level repeatable read", async (tx) => {
  for (const [label, query] of steps) {
    const start = performance.now();
    await query.run(tx);
    console.log(`${label.padEnd(26)} ${((performance.now() - start) / 1000).toFixed(1)}s`);
  }
  return await reconciliation.run(tx);
});
console.table(checks);
await db.close();

if (checks.some((check) => check.expected !== check.actual)) {
  console.error("a check failed: expected and actual differ");
  process.exit(1);
}
