# AlNour General Hospital — Database Optimization

A reproducible PostgreSQL indexing project based on the Advanced Database course brief and the April 2024 AlNour Hospital System Performance Report.

## Repository structure

- `SQL/00_create_schema.sql` — creates the nine-table schema in a fresh demo database. **Drops/recreates these tables; never run on data you need.**
- `SQL/01_generate_demo_data.sql` — generates a synthetic workload (not real patient data).
- `SQL/00_inspect_database.sql` — inspects schema, row counts, status values, date coverage, existing indexes, and foreign keys.
- `SQL/01_create_indexes.sql` — creates the proposed index set.
- `SQL/02_test_indexes.sql` — runs representative `EXPLAIN (ANALYZE, BUFFERS)` queries.
- `Documentation/problem-analysis.md` — maps ten reported problems to evidence, indexes, and test queries.
- `Documentation/execution-log.md` — evidence checklist for real execution.
- `Documentation/limitations-and-assumptions.md` — synthetic data and safety notes.

## Run from a fresh PostgreSQL database

Create a separate empty database, for example `alnoor_demo`, then connect to it.

1. Run `SQL/00_create_schema.sql`.
2. Run `SQL/01_generate_demo_data.sql`. This creates approximately 500k patients, 20k doctors, 1k rooms, 1m appointments, 1m diagnoses, 800k prescriptions, 1.5m lab results, 100k admissions, and 1m billing rows. It may take several minutes and requires disk space.
3. Run `SQL/00_inspect_database.sql`.
4. Verify `appointments.status` includes `active` (the synthetic generator creates it).
5. Run `SQL/01_create_indexes.sql`.
6. Run `SQL/02_test_indexes.sql`.
7. Record actual plans and timings in `Documentation/execution-log.md`; capture screenshots for submission.

## Required index mix

The proposed set contains 5 regular indexes, 3 composite indexes, and 2 partial indexes. See the problem analysis for the rationale and supporting quotations.

## Important

The assignment brief provides a schema and a performance report, not an actual hospital database dump. The included data generator creates **synthetic demonstration data only**. Do not represent it as real patient data.

The appointment partial index assumes the literal status `active`; verify this on the target database. The laboratory “latest year” archive requirement needs a fixed archive cutoff and maintenance policy; a rolling predicate using `CURRENT_DATE` is not appropriate for a PostgreSQL partial index.

PostgreSQL may choose a sequential scan when it is cheaper. Do not claim that every query must show an Index Scan or report performance gains until actual before/after measurements are captured on the same database.
