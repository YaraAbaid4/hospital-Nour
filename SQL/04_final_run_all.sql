-- =========================================================
-- AlNour General Hospital - Final Indexing & Test Script
-- Database: alnoor_demo
-- PostgreSQL
--
-- Run this script in pgAdmin Query Tool.
-- It creates the 11 project indexes, refreshes statistics,
-- runs the 11 EXPLAIN tests, and lists the project indexes.
-- =========================================================

-- 1. Create project indexes

CREATE INDEX IF NOT EXISTS idx_appointments_active_doctor_time
ON public.appointments (doctor_id, scheduled_at)
WHERE status = 'active';

CREATE INDEX IF NOT EXISTS idx_appointments_patient_scheduled
ON public.appointments (patient_id, scheduled_at DESC);

-- Recreate this index to guarantee the corrected definition.
DROP INDEX IF EXISTS public.idx_billing_unpaid_appointment;

CREATE INDEX idx_billing_unpaid_appointment
ON public.billing (appointment_id)
INCLUDE (id, amount, discount)
WHERE paid_at IS NULL;

CREATE INDEX IF NOT EXISTS idx_diagnoses_icd_code
ON public.diagnoses (icd_code);

CREATE INDEX IF NOT EXISTS idx_doctors_specialty
ON public.doctors (specialty);

CREATE INDEX IF NOT EXISTS idx_lab_results_patient_id
ON public.lab_results (patient_id);

CREATE INDEX IF NOT EXISTS idx_lab_results_test_taken
ON public.lab_results (test_name, taken_at DESC);

CREATE INDEX IF NOT EXISTS idx_patients_name
ON public.patients (name);

CREATE INDEX IF NOT EXISTS idx_prescriptions_drug_name
ON public.prescriptions (drug_name);

CREATE INDEX IF NOT EXISTS idx_rooms_type_floor
ON public.rooms (type, floor);

CREATE INDEX IF NOT EXISTS idx_admissions_patient_id
ON public.admissions (patient_id);

-- 2. Refresh planner statistics
ANALYZE;

-- 3. Performance tests
-- Test 1: Search patients by name
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.patients
WHERE name = (
    SELECT name
    FROM public.patients
    LIMIT 1
);

-- Test 2: Patient appointments ordered by date
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.appointments
WHERE patient_id = 100
ORDER BY scheduled_at DESC
LIMIT 10;

-- Test 3: Patient laboratory history
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.lab_results
WHERE patient_id = 100;

-- Test 4: Active appointments for a doctor
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.appointments
WHERE doctor_id = 100
  AND status = 'active'
ORDER BY scheduled_at;

-- Test 5: Rooms by type and floor
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.rooms
WHERE type = 'ICU'
  AND floor = 2;

-- Test 6: Lab test name within a date range
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.lab_results
WHERE test_name = 'Blood Glucose'
  AND taken_at >= TIMESTAMP '2025-01-01'
  AND taken_at < TIMESTAMP '2026-01-01'
ORDER BY taken_at DESC;

-- Test 7: Prescriptions by drug name
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.prescriptions
WHERE drug_name = 'Paracetamol';

-- Test 8: Diagnoses by ICD code
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.diagnoses
WHERE icd_code = 'J18.9';

-- Test 9: Doctors by specialty
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.doctors
WHERE specialty = 'Cardiology';

-- Test 10: Unpaid billing by appointment
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT id, appointment_id, amount, discount
FROM public.billing
WHERE paid_at IS NULL
  AND appointment_id = 100;

-- Test 11: Admissions by patient
EXPLAIN (ANALYZE, BUFFERS, VERBOSE)
SELECT *
FROM public.admissions
WHERE patient_id = 100;

-- 4. Verify the 11 project indexes
SELECT
    indexname,
    indexdef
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
ORDER BY indexname;
