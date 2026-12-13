// Open-Meteo free tier is 600/min, 5000/hour, 10000/day. We stay a bit under.
// BullMQ's own limiter counts jobs, but a request here can cost several calls,
// so each one is recorded in a Redis sorted set: score = time, member ends with its cost.
import { dayjs, now } from "./date";
import { connection } from "./queue";

const KEY = "usage";
const limits = [
  { seconds: 60, max: 500 },
  { seconds: 3600, max: 4500 },
  { seconds: 86400, max: 9500 },
];

/**
 * Thrown when today's call budget is used up. Waiting will not help until tomorrow.
 */
export class DailyLimit extends Error {}

/**
 * Thrown when the minute or hour budget is full.
 *
 * @param waitMs - how long to wait before trying again, in whole milliseconds
 *
 * @example
 * new TooMany(8000).message; // "rate limit, try again in 8s"
 */
export class TooMany extends Error {
  constructor(readonly waitMs: number) {
    super(`rate limit, try again in ${Math.ceil(waitMs / 1000)}s`);
  }
}

/**
 * How many API calls Open-Meteo counts for one request.
 * A request is 1 call up to 14 days and 10 variables, and grows in proportion above that.
 *
 * @param days - number of days asked, both ends included
 * @param variables - number of hourly variables asked
 * @returns the cost in calls, can be a fraction
 *
 * @example
 * cost(3, 9);   // 1    a short request
 * cost(91, 9);  // 6.5  91 / 14
 * cost(14, 15); // 1.5  15 / 10
 */
export function cost(days: number, variables: number) {
  return Math.max(days / 14, 1) * Math.max(variables / 10, 1);
}

/**
 * What was spent in the last `seconds` seconds, read from the Redis sorted set `usage`
 * (score = time in ms, member = "random-id:cost").
 *
 * @param seconds - size of the window: 60, 3600 or 86400
 * @returns `total`: calls spent in the window;
 *          `oldest`: time (ms) of the oldest one, `NaN` if the window is empty
 *
 * @example
 * // two requests in the last minute, costing 6.5 and 1
 * await used(60); // { total: 7.5, oldest: 1797148800000 }
 */
export async function used(seconds: number) {
  const entries = await connection.zrangebyscore(
    KEY,
    now().subtract(seconds, "second").valueOf(),
    "+inf",
    "WITHSCORES",
  );
  let total = 0;
  for (let i = 0; i < entries.length; i += 2) total += Number(entries[i]!.split(":")[1]);
  return { total, oldest: Number(entries[1]) };
}

/**
 * Reserves calls before a request: records them if all three windows have room.
 * Safe without a lock because the queue runs one job at a time.
 *
 * @param amount - cost of the request, see `cost()`
 * @returns nothing; it resolves when the calls are recorded
 * @throws {TooMany} minute or hour window is full
 * @throws {DailyLimit} day window is full
 *
 * @example
 * await spend(cost(91, 9)); // records 6.5 calls
 * // with 499 of 500 already spent this minute:
 * await spend(6.5);         // throws TooMany, nothing is recorded
 */
export async function spend(amount: number) {
  for (const { seconds, max } of limits) {
    const { total, oldest } = await used(seconds);
    if (total + amount <= max) continue;
    if (seconds === 86400) throw new DailyLimit("daily budget used");
    const freeIn = dayjs(oldest).add(seconds, "second").diff(now());
    throw new TooMany(Math.ceil(Math.min(Math.max(freeIn, 1000), 60_000)));
  }
  await connection.zremrangebyscore(KEY, 0, now().subtract(1, "day").valueOf());
  await connection.zadd(KEY, now().valueOf(), `${crypto.randomUUID()}:${amount}`);
}
