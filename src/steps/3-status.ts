/**
 * Step 3: show what is loaded (PostgreSQL), and what is queued, failed and spent (Redis).
 *
 * @example
 * bun run status
 */
import rowCounts from "../../sql/06_status/row_counts.sql";
import { db } from "../lib/db";
import { used } from "../lib/limiter";
import { connection, queue } from "../lib/queue";

console.table(await rowCounts.run(db)); // from PostgreSQL: what is loaded

// from Redis: what is queued, what failed, what was spent
console.log("queue:", await queue.getJobCounts("waiting", "active", "delayed", "failed"));
for (const job of await queue.getFailed(0, 9)) {
  console.log(
    `  failed: ${job.data.dataset} ${job.data.name} ${job.data.start}: ${job.failedReason}`,
  );
}
console.log(`API calls counted in the last 24h: ${Math.round((await used(86400)).total)} of 9500`);

await queue.close();
await connection.quit();
await db.close();
