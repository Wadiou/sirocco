// Redis holds the collector's state: the jobs (waiting, failed) and the calls spent.
import { Queue } from "bullmq";
import IORedis from "ioredis";
import type { Dataset } from "./datasets";

/**
 * The Redis connection, shared by the queue, the worker and the call budget.
 */
export const connection = new IORedis(process.env.REDIS_URL, {
  maxRetriesPerRequest: null, // required by BullMQ workers
});

/**
 * Queue name. The worker must use the same one.
 */
export const QUEUE = "collect";

/**
 * One API request to make, as stored in Redis.
 *
 * @example
 * {
 *   dataset: "weather", wilayaCode: 19, name: "Sétif",
 *   latitude: "36.19112", longitude: "5.41373",
 *   start: "2025-03-30", end: "2025-03-30"
 * }
 */
export type CollectJob = {
  dataset: Dataset;
  wilayaCode: number;
  name: string;
  latitude: string;
  longitude: string;
  start: string;
  end: string;
};

/**
 * The job queue. A job is tried 5 times, waiting 2s, 4s, 8s, 16s between tries.
 * Finished jobs are deleted, failed ones are kept for `status`.
 */
export const queue = new Queue<CollectJob>(QUEUE, {
  connection,
  defaultJobOptions: {
    attempts: 5,
    backoff: { type: "exponential", delay: 2000 },
    removeOnComplete: true, // what is loaded is in PostgreSQL
    removeOnFail: false, // keep failures to inspect them
  },
});
