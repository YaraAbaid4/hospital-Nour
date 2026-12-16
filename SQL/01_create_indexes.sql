-- AlNour Hospital — proposed indexes (5 regular, 3 composite, 2 partial)
-- IMPORTANT:
-- 1) Run 00_inspect_database.sql first.
-- 2) Verify appointments.status contains the literal 'active'. The report uses
--    the phrase “active appointments” but does not specify the stored value.
-- 3) Confirm the lab archive cutoff. DATE '2023-04-01' is a fixed report-period
--    example (report dated April 2024), not a continuously rolling 12-month rule.
--    Adjust it to the agreed archive boundary before running on production.
-- 4) Run during a maintenance window: CREATE INDEX takes locks while building.
--    For a live production system, consider CREATE INDEX CONCURRENTLY (outside
--    a transaction) and a deployment plan.

BEGIN;

-- REGULAR INDEXES (5)
CREATE INDEX IF NOT EXISTS idx_patients_name
    ON public.patients (name);

CREATE INDEX IF NOT EXISTS idx_lab_results_patient_id
    ON public.lab_results (patient_id);

CREATE INDEX IF NOT EXISTS idx_prescriptions_drug_name
    ON public.prescriptions (drug_name);

CREATE INDEX IF NOT EXISTS idx_diagnoses_icd_code
    ON public.diagnoses (icd_code);

CREATE INDEX IF NOT EXISTS idx_doctors_specialty
    ON public.doctors (specialty);

-- COMPOSITE INDEXES (3): column order follows the report's equality + range
-- access patterns, or the two fields explicitly searched together.
CREATE INDEX IF NOT EXISTS idx_appointments_patient_scheduled
    ON public.appointments (patient_id, scheduled_at DESC);

CREATE INDEX IF NOT EXISTS idx_rooms_type_floor
    ON public.rooms (type, floor);

CREATE INDEX IF NOT EXISTS idx_lab_results_test_taken
    ON public.lab_results (test_name, taken_at DESC);

-- PARTIAL INDEXES (2)
-- Confirm status='active' in the preflight output. If the real stored value
-- differs, change BOTH this predicate and its matching test query.
CREATE INDEX IF NOT EXISTS idx_appointments_active_doctor_time
    ON public.appointments (doctor_id, scheduled_at)
    WHERE status = 'active';

-- The brief says unpaid bills are a small fraction. NULL paid_at represents
-- unpaid bills according to the supplied table definition and business case.
-- INCLUDE columns support the unpaid-bills report and can enable an
-- index-only scan when visibility-map conditions permit.
CREATE INDEX IF NOT EXISTS idx_billing_unpaid_appointment
    ON public.billing (paid_at)
    INCLUDE (id, appointment_id, amount, discount)
    WHERE paid_at IS NULL;

COMMIT;

-- Refresh planner statistics after index creation.
ANALYZE public.patients;
ANALYZE public.lab_results;
ANALYZE public.prescriptions;
ANALYZE public.diagnoses;
ANALYZE public.doctors;
ANALYZE public.appointments;
ANALYZE public.rooms;
ANALYZE public.billing;

-- SECOND PARTIAL INDEX OPTION (LAB ARCHIVE):
-- The lab report explicitly says only the latest year is queried and older
-- records are served by a separate archive. Add this as the second partial
-- index instead of idx_billing_unpaid_appointment ONLY if the instructor expects
-- the lab archive requirement to be represented by a partial index. PostgreSQL
-- cannot use CURRENT_DATE in an index predicate; use a fixed archive boundary.
-- Example for a fixed boundary:
-- CREATE INDEX idx_lab_results_recent_test_taken
--   ON public.lab_results (test_name, taken_at DESC)
--   WHERE taken_at >= DATE '2023-04-01';
-- Note: that index overlaps idx_lab_results_test_taken; do not create both
-- without checking the actual workload and explaining the trade-off.
