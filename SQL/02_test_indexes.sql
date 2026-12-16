-- AlNour Hospital — query-plan tests
-- Run after 01_create_indexes.sql and ANALYZE.
-- First inspect normal plans. Planner choices depend on table size and selectivity.

\echo '1) Reception: patient lookup by name'
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, name, dob, phone
FROM public.patients
WHERE name = 'Patient 100';

\echo '2) Patient history: appointments by patient and time'
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, patient_id, doctor_id, scheduled_at, status
FROM public.appointments
WHERE patient_id = 100
ORDER BY scheduled_at DESC
LIMIT 20;

\echo '3) Emergency: laboratory history by patient'
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, patient_id, test_name, value, unit, taken_at, result_at
FROM public.lab_results
WHERE patient_id = 100
ORDER BY taken_at DESC
LIMIT 50;

\echo '4) Scheduling: active appointments for one doctor'
-- This query must use the SAME status literal as the partial index.
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, patient_id, doctor_id, scheduled_at
FROM public.appointments
WHERE status = 'active'
  AND doctor_id = 10
  AND scheduled_at >= TIMESTAMP '2024-04-01 00:00:00'
ORDER BY scheduled_at;

\echo '5) Admissions: room type and floor together'
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, room_number, type, floor, capacity
FROM public.rooms
WHERE type = 'ICU' AND floor = 2;

\echo '6) Laboratory: one test within a time range'
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, patient_id, test_name, value, unit, taken_at
FROM public.lab_results
WHERE test_name = 'Blood Glucose'
  AND taken_at >= TIMESTAMP '2024-01-01 00:00:00'
  AND taken_at <  TIMESTAMP '2024-04-01 00:00:00'
ORDER BY taken_at DESC;

\echo '7) Pharmacy: prescriptions by drug name'
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, appointment_id, drug_name, dosage, duration_days
FROM public.prescriptions
WHERE drug_name = 'Paracetamol';

\echo '8) Finance: cases by diagnosis code'
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, appointment_id, icd_code, description, severity
FROM public.diagnoses
WHERE icd_code = 'J18.9';

\echo '9) HR: doctors by specialty'
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, name, specialty, department
FROM public.doctors
WHERE specialty = 'Cardiology';

\echo '10) Finance: unpaid bills'
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, appointment_id, amount, discount
FROM public.billing
WHERE paid_at IS NULL;

-- Diagnostic only: ask PostgreSQL to consider index paths even on small/sample
-- tables. This is NOT a production tuning setting and does not prove the
-- default planner should choose an index for every query.
\echo '11) Diagnostic index eligibility check (sequential scans disabled locally)'
SET enable_seqscan = off;
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, name, dob, phone
FROM public.patients
WHERE name = 'Patient 100';
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, patient_id, doctor_id, scheduled_at, status
FROM public.appointments
WHERE patient_id = 100
ORDER BY scheduled_at DESC
LIMIT 20;
RESET enable_seqscan;
