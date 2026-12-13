import dayjs from "dayjs";
import utc from "dayjs/plugin/utc";

dayjs.extend(utc);

/**
 * The current moment in UTC, so dates do not depend on the machine's time zone.
 *
 * @returns a Day.js object
 *
 * @example
 * now().format("YYYY-MM-DD");                      // "2026-12-13"
 * now().subtract(1, "day").format("YYYY-MM-DD"); // "2026-12-12"
 */
export const now = () => dayjs.utc();
export { dayjs };
