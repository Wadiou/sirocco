/**
 * Step 2: backfill and sync are the same program. Find what is missing, queue it, work the queue.
 *
 * Options, all optional:
 * - `--from`   first day, default `START_DATE` from .env
 * - `--to`     last day, default yesterday
 * - `--wilaya` one wilaya code, default all
 *
 * @example
 * bun run backfill -- --wilaya 19 --from 2025-01-01 --to 2025-01-31
 * // 2 jobs to do, 2025-01-01 to 2025-01-31
 * // ██████████░░░░░░░░░░ 50%  1/2 · weather Sétif 2025-01-01 · 2 calls this hour
 */
import { parseArgs } from "node:util";
import { Worker } from "bullmq";
import { datasets, type Dataset } from "../lib/datasets";
import { now } from "../lib/date";
import { db } from "../lib/db";
import { DailyLimit, TooMany, used } from "../lib/limiter";
import { progressLine, statusLine } from "../lib/progress";
import { connection, queue, QUEUE, type CollectJob } from "../lib/queue";
import { runJob } from "../lib/run-job";

const { values } = parseArgs({
  args: Bun.argv.slice(2),
  options: {
    from: { type: "string" },
    to: { type: "string" },
    wilaya: { type: "string" }, // e.g. --wilaya 19, for a quick test
  },
});
const yesterday = now().subtract(1, "day").format("YYYY-MM-DD"); // today is not finished
const from_date = values.from ?? process.env.START_DATE;
const to_date = values.to ?? yesterday;
const wilaya = values.wilaya ? Number(values.wilaya) : null;

// 1. plan: ask PostgreSQL what is not loaded yet
const jobs: CollectJob[] = [];
for (const dataset of Object.keys(datasets) as Dataset[]) {
  const rows = await datasets[dataset].missing.run(db, { from_date, to_date, wilaya });
  for (const row of rows) {
    jobs.push({
      dataset,
      wilayaCode: row.wilaya_code,
      name: row.name,
      latitude: row.latitude,
      longitude: row.longitude,
      start: row.start_date,
      end: row.end_date,
    });
  }
}
jobs.sort((a, b) => a.start.localeCompare(b.start));

// 2. queue: one job per dataset, wilaya and quarter
// The queue only ever holds this run's plan: jobs left by an earlier run are dropped.
// Nothing is lost, the plan above comes from what PostgreSQL is still missing.
await queue.obliterate({ force: true });
await queue.setGlobalConcurrency(1); // one request at a time, so the budget stays exact
/**
 * Redis id of a job: the same request cannot be queued twice.
 *
 * @param job - the request
 * @returns dataset, wilaya and month of the first day
 *
 * @example
 * id({ dataset: "air", wilayaCode: 19, start: "2025-03-30", ... }); // "air-19-2025-03"
 */
const id = (job: CollectJob) => `${job.dataset}-${job.wilayaCode}-${job.start.slice(0, 7)}`;
await queue.addBulk(
  jobs.map((job) => ({ name: job.dataset, data: job, opts: { jobId: id(job) } })),
);
console.log(`${jobs.length} jobs to do, ${from_date} to ${to_date}`);

// 3. work until the queue is empty
let done = 0;
let failed = 0;
let current = ""; // the job being fetched
let waitUntil = now(); // in the past: not waiting
const status = statusLine();
let dailyLimit = false;

/**
 * Stops the queue for a while and puts the job back, without counting a failed attempt.
 *
 * @param ms - how long, in milliseconds
 * @returns the special error the worker must throw
 *
 * @example
 * throw await pause(8000);
 */
async function pause(ms: number) {
  await queue.rateLimit(ms);
  return Worker.RateLimitError();
}

const worker = new Worker<CollectJob>(
  QUEUE,
  async (job) => {
    const { dataset, name, start } = job.data;
    current = `${dataset} ${name} ${start}`;
    try {
      await runJob(job.data);
      done++;
    } catch (err) {
      if (err instanceof TooMany) {
        waitUntil = now().add(err.waitMs, "millisecond");
        throw await pause(err.waitMs);
      }
      if (err instanceof DailyLimit) {
        dailyLimit = true;
        throw await pause(1000);
      }
      throw err; // BullMQ retries it with backoff
    }
  },
  { connection, limiter: { max: 10, duration: 1000 } },
);

worker.on("error", (err) => status.print(err.message));
worker.on("failed", (job, err) => {
  if (!job?.finishedOn) return status.print(`retrying: ${err.message}`);
  failed++;
  status.print(`failed: ${job.data.dataset} ${job.data.name} ${job.data.start}: ${err.message}`);
});

async function draw() {
  const wait = waitUntil.diff(now(), "second");
  const notes = [
    current,
    `${Math.round((await used(3600)).total)} calls this hour`,
    failed > 0 ? `${failed} failed` : "",
    wait > 0 ? `limit reached, waiting ${wait}s` : "",
  ];
  status.draw(progressLine(done + failed, jobs.length, notes));
}

while (!dailyLimit) {
  const counts = await queue.getJobCounts("waiting", "active", "delayed", "prioritized");
  if (Object.values(counts).every((n) => n === 0)) break;
  await draw();
  await Bun.sleep(500);
}
await draw();
status.end();
if (dailyLimit) console.log("Daily limit reached. Run the same command tomorrow, it resumes here.");

await worker.close();
await queue.close();
await connection.quit();
await db.close();
