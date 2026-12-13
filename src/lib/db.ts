import { SQL } from "bun";

/**
 * The PostgreSQL connection pool, built from `DATABASE_URL`.
 * Pass it (or a transaction) to a query's `.run()`.
 *
 * @example
 * const rows = await rowCounts.run(db);
 * await db.begin(async (tx) => clearHourly.run(tx)); // inside a transaction
 */
export const db = new SQL(process.env.DATABASE_URL);
