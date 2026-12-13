/**
 * Refill the two hourly tables from the stored answers, without any API call.
 * All in one transaction: if it fails, the old rows stay.
 *
 * @example
 * bun run rebuild // "rebuilt from 6 stored answers"
 */
import allResponses from "../../sql/07_rebuild/2_all_responses.sql";
import clearHourly from "../../sql/07_rebuild/1_clear_hourly.sql";
import { datasets, type Dataset } from "../lib/datasets";
import { db } from "../lib/db";

await db.begin(async (tx) => {
  await clearHourly.run(tx);
  const responses = await allResponses.run(tx);
  for (const r of responses)
    await datasets[r.dataset as Dataset].load.run(tx, { response_id: r.id });
  console.log(`rebuilt from ${responses.length} stored answers`);
});
await db.close();
