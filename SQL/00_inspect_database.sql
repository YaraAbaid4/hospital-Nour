-- AlNour Hospital: preflight inspection.
-- pgAdmin-compatible SQL: no psql-only backslash commands.
-- Run this BEFORE creating indexes. Review all result grids.

-- 1) Tables and columns
SELECT table_name, column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public'
  AND table_name IN ('patients','doctors','rooms','appointments','diagnoses',
                     'prescriptions','lab_results','admissions','billing')
ORDER BY table_name, ordinal_position;

-- 2) Exact row counts (may take time on large tables)
SELECT 'patients' AS table_name, count(*) AS row_count FROM public.patients
UNION ALL SELECT 'doctors', count(*) FROM public.doctors
UNION ALL SELECT 'rooms', count(*) FROM public.rooms
UNION ALL SELECT 'appointments', count(*) FROM public.appointments
UNION ALL SELECT 'diagnoses', count(*) FROM public.diagnoses
UNION ALL SELECT 'prescriptions', count(*) FROM public.prescriptions
UNION ALL SELECT 'lab_results', count(*) FROM public.lab_results
UNION ALL SELECT 'admissions', count(*) FROM public.admissions
UNION ALL SELECT 'billing', count(*) FROM public.billing
ORDER BY table_name;

-- 3) Actual appointment statuses — REQUIRED before the partial index
SELECT status, count(*) AS row_count
FROM public.appointments
GROUP BY status
ORDER BY row_count DESC;

-- 4) Laboratory date coverage — REQUIRED before choosing the fixed cutoff
SELECT min(taken_at) AS oldest_result,
       max(taken_at) AS newest_result,
       count(*) FILTER (WHERE taken_at >= DATE '2023-04-01') AS from_2023_04_01,
       count(*) FILTER (WHERE taken_at <  DATE '2023-04-01') AS before_2023_04_01
FROM public.lab_results;

-- 5) Unpaid billing distribution
SELECT count(*) AS all_bills,
       count(*) FILTER (WHERE paid_at IS NULL) AS unpaid_bills,
       count(*) FILTER (WHERE paid_at IS NOT NULL) AS paid_bills
FROM public.billing;

-- 6) Existing indexes
SELECT schemaname, tablename, indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND tablename IN ('patients','doctors','rooms','appointments','diagnoses',
                    'prescriptions','lab_results','admissions','billing')
ORDER BY tablename, indexname;

-- 7) Foreign-key constraints
SELECT tc.table_name, kcu.column_name, ccu.table_name AS foreign_table_name,
       ccu.column_name AS foreign_column_name
FROM information_schema.table_constraints tc
JOIN information_schema.key_column_usage kcu
  ON tc.constraint_name = kcu.constraint_name
 AND tc.constraint_schema = kcu.constraint_schema
JOIN information_schema.constraint_column_usage ccu
  ON ccu.constraint_name = tc.constraint_name
 AND ccu.constraint_schema = tc.constraint_schema
WHERE tc.constraint_type = 'FOREIGN KEY'
  AND tc.table_schema = 'public'
ORDER BY tc.table_name, kcu.column_name;
