-- ============================================================
-- AlNour General Hospital - Live TA Verification
-- Database: alnoor_demo
-- Purpose: Safe, read-only checks to demonstrate project work.
-- Run each numbered section separately in pgAdmin Query Tool.
-- No DROP, DELETE, TRUNCATE, or data modifications are included.
-- ============================================================

-- ------------------------------------------------------------
-- 0. Confirm the connected database
-- Expected: alnoor_demo
-- ------------------------------------------------------------
SELECT current_database() AS connected_database,
       current_user AS connected_user,
       version() AS postgresql_version;


-- ------------------------------------------------------------
-- 1. Verify that all 9 required tables exist
-- Expected: 9 rows
-- ------------------------------------------------------------
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
  AND table_name IN (
      'patients',
      'doctors',
      'rooms',
      'appointments',
      'diagnoses',
      'prescriptions',
      'lab_results',
      'admissions',
      'billing'
  )
ORDER BY table_name;


-- ------------------------------------------------------------
-- 2. Verify demo row counts
-- Expected counts from the generated demo dataset:
-- patients       500000
-- doctors         20000
-- rooms            1000
-- appointments  1000000
-- diagnoses     1000000
-- prescriptions  800000
-- lab_results   1500000
-- admissions     100000
-- billing       1000000
-- ------------------------------------------------------------
SELECT 'patients' AS table_name, COUNT(*) AS total_rows FROM public.patients
UNION ALL
SELECT 'doctors', COUNT(*) FROM public.doctors
UNION ALL
SELECT 'rooms', COUNT(*) FROM public.rooms
UNION ALL
SELECT 'appointments', COUNT(*) FROM public.appointments
UNION ALL
SELECT 'diagnoses', COUNT(*) FROM public.diagnoses
UNION ALL
SELECT 'prescriptions', COUNT(*) FROM public.prescriptions
UNION ALL
SELECT 'lab_results', COUNT(*) FROM public.lab_results
UNION ALL
SELECT 'admissions', COUNT(*) FROM public.admissions
UNION ALL
SELECT 'billing', COUNT(*) FROM public.billing
ORDER BY table_name;


-- ------------------------------------------------------------
-- 3. Verify appointment status distribution
-- Expected: active 600000, cancelled 200000, completed 200000
-- ------------------------------------------------------------
SELECT status, COUNT(*) AS total_rows
FROM public.appointments
GROUP BY status
ORDER BY status;


-- ------------------------------------------------------------
-- 4. Verify paid/unpaid billing distribution
-- Expected: unpaid 50000, paid 950000
-- ------------------------------------------------------------
SELECT
    CASE WHEN paid_at IS NULL THEN 'Unpaid' ELSE 'Paid' END AS payment_status,
    COUNT(*) AS total_rows
FROM public.billing
GROUP BY CASE WHEN paid_at IS NULL THEN 'Unpaid' ELSE 'Paid' END
ORDER BY payment_status;


-- ------------------------------------------------------------
-- 5. Verify foreign-key relationships
-- Expected: 8 foreign-key constraints
-- ------------------------------------------------------------
SELECT
    tc.constraint_name,
    tc.table_name,
    kcu.column_name,
    ccu.table_name AS referenced_table,
    ccu.column_name AS referenced_column
FROM information_schema.table_constraints AS tc
JOIN information_schema.key_column_usage AS kcu
  ON tc.constraint_name = kcu.constraint_name
 AND tc.table_schema = kcu.table_schema
JOIN information_schema.constraint_column_usage AS ccu
  ON ccu.constraint_name = tc.constraint_name
 AND ccu.constraint_schema = tc.constraint_schema
WHERE tc.constraint_type = 'FOREIGN KEY'
  AND tc.table_schema = 'public'
ORDER BY tc.table_name, tc.constraint_name;


-- ------------------------------------------------------------
-- 6. Verify the 11 project indexes and their definitions
-- Expected: 11 rows
-- ------------------------------------------------------------
SELECT indexname, tablename, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN (
      'idx_appointments_active_doctor_time',
      'idx_appointments_patient_scheduled',
      'idx_billing_unpaid_appointment',
      'idx_diagnoses_icd_code',
      'idx_doctors_specialty',
      'idx_lab_results_patient_id',
      'idx_lab_results_test_taken',
      'idx_patients_name',
      'idx_prescriptions_drug_name',
      'idx_rooms_type_floor',
      'idx_admissions_patient_id'
  )
ORDER BY tablename, indexname;


-- ------------------------------------------------------------
-- 7. Count project indexes by structural category.
-- Categories overlap: a partial index can also be composite.
-- Expected:
-- Partial indexes: 2
-- Composite indexes: 4
-- Regular single-column, non-partial indexes: 6
-- ------------------------------------------------------------
SELECT
    COUNT(*) FILTER (
        WHERE indexdef ILIKE '% WHERE %'
    ) AS partial_indexes,
    COUNT(*) FILTER (
        WHERE (
            SELECT COUNT(*)
            FROM regexp_matches(
                substring(indexdef FROM '\\((.*)\\)'),
                ',',
                'g'
            )
        ) >= 1
    ) AS composite_indexes,
    COUNT(*) FILTER (
        WHERE indexdef NOT ILIKE '% WHERE %'
          AND regexp_count(
              split_part(
                  split_part(indexdef, ' INCLUDE ', 1),
                  ' WHERE ',
                  1
              ),
              ','
          ) = 0
    ) AS regular_indexes
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN (
      'idx_appointments_active_doctor_time',
      'idx_appointments_patient_scheduled',
      'idx_billing_unpaid_appointment',
      'idx_diagnoses_icd_code',
      'idx_doctors_specialty',
      'idx_lab_results_patient_id',
      'idx_lab_results_test_taken',
      'idx_patients_name',
      'idx_prescriptions_drug_name',
      'idx_rooms_type_floor',
      'idx_admissions_patient_id'
  );


-- ------------------------------------------------------------
-- 8. Refresh planner statistics (safe maintenance command)
-- Run before demonstrating query plans if needed.
-- ------------------------------------------------------------
ANALYZE;


-- ------------------------------------------------------------
-- 9. Demonstrate index usage with EXPLAIN ANALYZE
-- Run these one at a time and point out Index Scan,
-- Bitmap Index Scan, or Index Only Scan and the Index Cond.
-- A Bitmap Heap Scan with a Bitmap Index Scan child still
-- means the index is being used.
-- ------------------------------------------------------------

-- 9.1 Patients by name
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.patients
WHERE name = (
    SELECT name FROM public.patients LIMIT 1
);

-- 9.2 Appointments by patient and date
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.appointments
WHERE patient_id = 100
ORDER BY scheduled_at DESC
LIMIT 10;

-- 9.3 Lab results by patient
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.lab_results
WHERE patient_id = 100;

-- 9.4 Active appointments by doctor
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.appointments
WHERE doctor_id = 100
  AND status = 'active'
ORDER BY scheduled_at;

-- 9.5 Rooms by type and floor
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.rooms
WHERE type = 'ICU'
  AND floor = 2;

-- 9.6 Lab test by name and date range
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.lab_results
WHERE test_name = 'Blood Glucose'
  AND taken_at >= TIMESTAMP '2025-01-01'
  AND taken_at < TIMESTAMP '2026-01-01'
ORDER BY taken_at DESC;

-- 9.7 Prescriptions by drug
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.prescriptions
WHERE drug_name = 'Paracetamol';

-- 9.8 Diagnoses by ICD code
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.diagnoses
WHERE icd_code = 'J18.9';

-- 9.9 Doctors by specialty
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.doctors
WHERE specialty = 'Cardiology';

-- 9.10 Unpaid billing by appointment
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT id, appointment_id, amount, discount
FROM public.billing
WHERE paid_at IS NULL
  AND appointment_id = 100;

-- 9.11 Admissions by patient
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.admissions
WHERE patient_id = 100;


-- ------------------------------------------------------------
-- 10. Final compact index inventory
-- Expected: 11 project-specific indexes
-- ------------------------------------------------------------
SELECT COUNT(*) AS project_index_count
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname LIKE 'idx_%';
