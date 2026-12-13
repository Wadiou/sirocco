# Sirocco

Hourly weather and Saharan dust for Algeria's 58 wilayas, collected from [Open-Meteo](https://open-meteo.com/) into PostgreSQL. The `public` schema is the source database of the BI mini-project; an ETL in SQL moves it through `staging` into a star schema in `warehouse`, shown on a Superset dashboard.

## Steps and SQL

All SQL lives in `.sql` files, one folder per step. The TypeScript only decides which file to run.

| Step         | SQL                 | What happens                                                 | Run by     |
| ------------ | ------------------- | ------------------------------------------------------------ | ---------- |
| 1. Schema    | `sql/01_schema/`    | source tables and the raw answers table                      | `setup`    |
| 2. Seed      | `sql/02_seed/`      | insert the 58 wilayas                                        | `setup`    |
| 3. Plan      | `sql/03_plan/`      | find the days not loaded yet, one job per wilaya and quarter | `backfill` |
| 4. Fetch     | `sql/04_fetch/`     | keep the raw answer                                          | `backfill` |
| 5. Load      | `sql/05_load/`      | answer to hourly rows                                        | `backfill` |
| 6. Status    | `sql/06_status/`    | what is loaded                                               | `status`   |
| 7. Rebuild   | `sql/07_rebuild/`   | refill the tables from stored answers                        | `rebuild`  |
| 8. Extract   | `sql/08_extract/`   | copy into `staging`, only rows written since last run        | `etl`      |
| 9. Transform | `sql/09_transform/` | move invalid rows out of `staging`, with a reason            | `etl`      |
| 10. Load     | `sql/10_load/`      | dimensions, then the fact table in `warehouse`               | `etl`      |
| 11. Check    | `sql/11_check/`     | rows extracted = kept + rejected, one fact per hour          | `etl`      |

[Reylo](https://reylo.dev) imports each query file into TypeScript and checks it against the database.

```text
sql/                 one folder per step (above)
src/steps/           the programs you run
src/lib/             database, queue, one job, API call, rate limiter, datasets
```

## Run it

Needs Bun, Docker and Node 24 or later (for the type check).

```bash
bun install
cp .env.example .env
bun run up          # PostgreSQL 5433, Redis 6381, Superset 8088 (first start takes a minute or two)
bun run setup       # tables and wilayas
bun run backfill    # collect; run it again to resume or to fetch new days
bun run status
bun run etl         # staging and warehouse; run it again after new data
```

| Command                   | Does                                                       |
| ------------------------- | ---------------------------------------------------------- |
| `bun run rebuild`         | refill the hourly tables from stored answers, no API calls |
| `bun run typecheck`       | check the TypeScript and every query (database must be up) |
| `bun run lint` / `format` | oxlint / oxfmt                                             |
| `bun run check`           | format check, lint and type check                          |
| `bun run dump`            | write the source data to `dump.sql`                        |
| `bun run down` / `reset`  | stop; `reset` also deletes the data                        |

`bun run backfill -- --wilaya 19 --from 2025-01-01 --to 2025-01-31` collects a small part.

## Warehouse

Grain of `fact_hourly`: one wilaya, one hour (Algerian time).

```mermaid
erDiagram
  dim_wilaya ||--o{ fact_hourly : wilaya_key
  dim_date ||--o{ fact_hourly : date_key
  dim_time ||--o{ fact_hourly : time_key
  dim_weather ||--o{ fact_hourly : weather_key
```

## Dashboard

Open http://localhost:8088 and sign in with `SUPERSET_ADMIN_USER` and `SUPERSET_ADMIN_PASSWORD` from `.env`. The dashboard has 8 charts of different types and reads `warehouse` only.

- `superset/dashboard/`: the dashboard as files, imported on the first start
- `superset/sirocco_dashboard_export.zip`: Superset's own export of it, for the hand-in
- `bun run dashboard`: import the files again, replacing changes made to these charts in Superset

## Jobs

| Kept in    | What                                             |
| ---------- | ------------------------------------------------ |
| Redis      | job queue and failures (BullMQ), API calls spent |
| PostgreSQL | the data, and every raw answer                   |

Jobs run one at a time, with up to 5 attempts and exponential backoff. What still has to be fetched is worked out from the tables, so `backfill` can be run again at any time, even after Redis is wiped.

## Rate limits

The free tier allows 600 calls a minute, 5,000 an hour and 10,000 a day; a request over 14 days counts as several calls. The collector stays below that, records what it spent, and stops when the daily budget is used. A full backfill from 2023 needs two days.

Weather data by Open-Meteo.com, CC BY 4.0, non-commercial use.
