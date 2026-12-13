// One request, no retry loop here: BullMQ retries the job.
import { UnrecoverableError } from "bullmq";
import { DailyLimit, spend, TooMany } from "./limiter";

/**
 * Calls the API once, after reserving its cost in the call budget.
 * It does not retry: it throws, and the error type tells the worker what to do.
 *
 * @param url - full request URL, query string included
 * @param price - how many API calls this request counts as, see `cost()`
 * @returns the parsed JSON answer
 * @throws {TooMany} rate limit reached: the job waits, then runs again
 * @throws {DailyLimit} no budget left today: the program stops
 * @throws {UnrecoverableError} 4xx, our request is wrong: no retry
 * @throws {Error} 5xx or network problem: BullMQ retries with backoff
 *
 * @example
 * const url = new URL("https://archive-api.open-meteo.com/v1/archive");
 * url.search = "latitude=36.19&longitude=5.41&start_date=2025-01-01&end_date=2025-01-02&hourly=temperature_2m";
 * const answer = await get(url, 1);
 * // { latitude: 36.19, hourly: { time: ["2025-01-01T00:00", ...], temperature_2m: [3.9, ...] }, ... }
 */
export async function get(url: URL, price: number): Promise<any> {
  await spend(price);
  const res = await fetch(url, { signal: AbortSignal.timeout(60_000) });
  if (res.ok) return await res.json();

  const text = await res.text();
  if (res.status === 429) {
    if (/daily/i.test(text)) throw new DailyLimit(text);
    const retryAfter = Number(res.headers.get("retry-after"));
    throw new TooMany((retryAfter || (/hourly/i.test(text) ? 600 : 65)) * 1000);
  }
  // 4xx is our mistake, retrying will not help. 5xx is retried.
  const message = `${res.status}: ${text}`;
  throw res.status < 500 ? new UnrecoverableError(message) : new Error(message);
}
