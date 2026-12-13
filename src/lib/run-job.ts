import saveResponse from "../../sql/04_fetch/save_response.sql";
import { get } from "./api";
import { datasets } from "./datasets";
import { dayjs } from "./date";
import { db } from "./db";
import { cost } from "./limiter";
import type { CollectJob } from "./queue";

/**
 * Does one job: call the API, then store the raw answer and its rows together.
 *
 * @param job - which dataset, wilaya and date range
 * @returns nothing; the rows are in PostgreSQL when it resolves
 * @throws the errors of `get()`; nothing is stored in that case
 *
 * @example
 * await runJob({
 *   dataset: "weather", wilayaCode: 19, name: "Sétif",
 *   latitude: "36.19112", longitude: "5.41373",
 *   start: "2025-01-01", end: "2025-01-02",
 * }); // 48 rows in weather_hourly, 1 row in collector.response
 */
export async function runJob(job: CollectJob) {
  const { url, variables, load } = datasets[job.dataset];
  const request = new URL(url);
  request.search = new URLSearchParams({
    latitude: job.latitude,
    longitude: job.longitude,
    start_date: job.start,
    end_date: job.end,
    hourly: variables.join(","),
  }).toString();

  const days = dayjs(job.end).diff(job.start, "day") + 1;
  const payload = await get(request, cost(days, variables.length));

  // all or nothing: stored answer and rows
  await db.begin(async (tx) => {
    const { id } = await saveResponse.run(tx, {
      dataset: job.dataset,
      wilaya_code: job.wilayaCode,
      payload,
    });
    await load.run(tx, { response_id: id });
  });
}
