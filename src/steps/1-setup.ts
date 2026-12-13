/**
 * Step 1: create the tables, then insert the wilayas, running the SQL files in name order.
 * Safe to run again: tables and wilayas that exist are left alone.
 *
 * @example
 * bun run setup // "schema ready, wilayas inserted"
 */
import { readdir } from "node:fs/promises";
import { db } from "../lib/db";

for (const folder of ["sql/01_schema", "sql/02_seed"]) {
  for (const file of (await readdir(folder)).sort()) {
    await db.unsafe(await Bun.file(`${folder}/${file}`).text());
  }
}
console.log("schema ready, wilayas inserted");
await db.close();
