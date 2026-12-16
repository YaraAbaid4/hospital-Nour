# Execution Log

Record the real database environment and measured results here. Do not fill in timings or plans until the SQL has been run.

## Environment

- PostgreSQL version:
- Database/schema:
- Dataset source:
- Date tested:

## Preflight

- [ ] All nine expected tables exist.
- [ ] Column names/types match the project brief.
- [ ] Actual `appointments.status` values inspected.
- [ ] Laboratory archive cutoff confirmed.
- [ ] Existing indexes recorded.
- [ ] Row counts recorded.

## Index deployment

- [ ] Five regular indexes created.
- [ ] Three composite indexes created.
- [ ] Two partial indexes created.
- [ ] `ANALYZE` completed.

## Evidence

For each test query, attach a screenshot or paste:
- SQL statement
- `EXPLAIN (ANALYZE, BUFFERS)` output
- Planning time and execution time
- Whether the normal planner selected an index path

No benchmark result is claimed by the starter repository.
