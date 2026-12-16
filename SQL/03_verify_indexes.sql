-- AlNour Hospital — post-deployment verification
-- Run after 01_create_indexes.sql and after executing the test queries.
-- This verifies definitions and usage counters; it does not fabricate benchmark results.

-- 1) Confirm all ten proposed indexes exist and inspect their definitions.
SELECT tablename, indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN (
    'idx_patients_name',
    'idx_lab_results_patient_id',
    'idx_prescriptions_drug_name',
    'idx_diagnoses_icd_code',
    'idx_doctors_specialty',
    'idx_appointments_patient_scheduled',
    'idx_rooms_type_floor',
    'idx_lab_results_test_taken',
    'idx_appointments_active_doctor_time',
    'idx_billing_unpaid_appointment'
  )
ORDER BY tablename, indexname;

-- 2) Count the proposed indexes. Expected after successful deployment: 10.
SELECT count(*) AS proposed_indexes_found
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN (
    'idx_patients_name',
    'idx_lab_results_patient_id',
    'idx_prescriptions_drug_name',
    'idx_diagnoses_icd_code',
    'idx_doctors_specialty',
    'idx_appointments_patient_scheduled',
    'idx_rooms_type_floor',
    'idx_lab_results_test_taken',
    'idx_appointments_active_doctor_time',
    'idx_billing_unpaid_appointment'
  );

-- 3) Index size and usage statistics. idx_scan is meaningful only after
--    running the corresponding workload; counters may reset after restart.
SELECT s.relname AS table_name,
       i.indexrelname AS index_name,
       i.idx_scan,
       pg_size_pretty(pg_relation_size(i.indexrelid)) AS index_size
FROM pg_stat_user_indexes i
JOIN pg_class s ON s.oid = i.relid
WHERE s.relnamespace = 'public'::regnamespace
  AND i.indexrelname LIKE 'idx\_%' ESCAPE '\'
ORDER BY s.relname, i.indexrelname;

-- 4) Table statistics after ANALYZE.
SELECT relname AS table_name,
       n_live_tup AS estimated_live_rows,
       last_analyze,
       last_autoanalyze
FROM pg_stat_user_tables
WHERE schemaname = 'public'
ORDER BY relname;
