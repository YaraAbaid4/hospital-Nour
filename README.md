# AlNour General Hospital — Database Optimization

PostgreSQL indexing project for the Advanced Database course.

## Project scope

This repository addresses the performance issues documented in the April 2024 AlNour General Hospital System Performance Report. The required deliverables are:
- At least 10 performance problems, each with a description, supporting report quote, index definition, and test query.
- At least 5 regular, 3 composite, and 2 partial indexes.
- Before/after query-plan inspection using `EXPLAIN (ANALYZE, BUFFERS)`.

## Repository structure

- `SQL/00_inspect_database.sql` — inspect the supplied schema, row counts, status values, and existing indexes before making changes.
- `SQL/01_create_indexes.sql` — create the proposed indexes in a transaction.
- `SQL/02_test_indexes.sql` — run representative test queries and inspect execution plans.
- `Documentation/problem-analysis.md` — map report evidence to the proposed indexes and explain assumptions.

## Important execution order

1. Connect to the PostgreSQL database containing the nine AlNour tables.
2. Run `SQL/00_inspect_database.sql` and save its output.
3. Check the actual values in `appointments.status`. The report describes upcoming appointments as “active”, but does not provide the literal stored status value. The proposed partial appointment index therefore uses a clearly marked assumption that must be verified before execution.
4. Review the fixed date boundary for the laboratory partial index. The report is dated April 2024 and says users consult the latest year; the script uses 2023-04-01 as the report-period boundary. A rolling “last 12 months” partial index cannot use `CURRENT_DATE` in its predicate because index predicates must be immutable. Rebuild/update the fixed boundary as part of a scheduled maintenance process if this is a live system.
5. Run `SQL/01_create_indexes.sql`, then `ANALYZE` and `SQL/02_test_indexes.sql`.

## Notes on query plans

PostgreSQL may correctly choose a sequential scan when a table is small or a query returns a large proportion of its rows. Do not interpret a sequential scan by itself as proof that an index is defective. The test script temporarily disables sequential scans only as a diagnostic to confirm index eligibility, then restores the planner setting. Compare normal planner behavior separately.

## Schema

The scripts expect the nine tables and columns listed in the project brief: `patients`, `doctors`, `rooms`, `appointments`, `diagnoses`, `prescriptions`, `lab_results`, `admissions`, and `billing`.

## Status

Initial implementation and documentation. Actual execution-plan results must be captured from the course database; this repository does not claim that indexes have already been tested against the user's database.
