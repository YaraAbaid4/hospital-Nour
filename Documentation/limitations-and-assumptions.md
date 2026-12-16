# Dataset and Execution Limitations

## Important distinction

The project brief provides a schema and a performance report, but does not provide a hospital database dump. The repository therefore includes a reproducible **synthetic dataset generator** for development and demonstration. It is not actual AlNour Hospital data and must never be described as such.

## Synthetic data profile

The generator creates 500,000 synthetic patients, 20,000 doctors, 1,000 rooms, 1,000,000 appointments, 1,000,000 diagnoses, 800,000 prescriptions, 1,500,000 laboratory results, 100,000 admissions, and 1,000,000 billing rows. This is intended to make query-plan experiments more representative than tiny sample tables. Generation can require substantial disk space and several minutes.

## Safe run order

1. Create a separate empty PostgreSQL database, such as `alnoor_demo`.
2. Run `SQL/00_create_schema.sql`. It drops and recreates the nine project tables, so never run it against a database with data you need.
3. Run `SQL/01_generate_demo_data.sql`.
4. Run `SQL/00_inspect_database.sql`.
5. Verify that appointment statuses include `active`; the synthetic generator intentionally creates that value.
6. Run `SQL/01_create_indexes.sql` and then `SQL/02_test_indexes.sql`.

## Index selection caveats

- The partial appointment index assumes `status = 'active'`. Confirm the actual stored value before deploying to any non-demo database.
- The lab archive requirement describes a moving “latest year” concept. PostgreSQL partial-index predicates cannot safely use `CURRENT_DATE`; a fixed cutoff requires an explicit archive policy and maintenance process.
- The report's city and payment-method aggregate queries may still correctly use sequential scans. An index does not guarantee a faster full-table aggregation.
- Use normal `EXPLAIN (ANALYZE, BUFFERS)` output as the actual evidence. Do not claim a speedup unless before/after measurements are captured on the same dataset and environment.
