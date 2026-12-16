-- AlNour General Hospital — SYNTHETIC demo data generator
-- Run only after 00_create_schema.sql.
-- This is generated test data, NOT real patient information.
-- Approximate volume: 500k patients, 20k doctors, 1k rooms,
-- 1m appointments, 1m diagnoses, 800k prescriptions, 1.5m lab results,
-- 100k admissions, and 1m billing rows.
-- Generation may take several minutes and requires adequate disk space.

INSERT INTO public.patients (id, name, dob, gender, blood_type, phone, city, registered_at)
SELECT g,
       'Patient ' || g,
       DATE '1940-01-01' + ((g * 13) % 25000)::int,
       (ARRAY['Female','Male'])[(g % 2)::int + 1],
       (ARRAY['A+','A-','B+','B-','AB+','AB-','O+','O-'])[(g % 8)::int + 1],
       '010' || lpad((g % 100000000)::text, 8, '0'),
       (ARRAY['Cairo','Alexandria','Tanta','Mansoura','Giza'])[(g % 5)::int + 1],
       TIMESTAMP '2019-01-01' + ((g % 1800)::int * INTERVAL '1 day')
FROM generate_series(1, 500000) AS g;

INSERT INTO public.doctors (id, name, specialty, license_no, hire_date, department)
SELECT g,
       'Doctor ' || g,
       (ARRAY['Cardiology','Pediatrics','Surgery','Neurology','Internal Medicine',
              'Orthopedics','Emergency','Dermatology'])[(g % 8)::int + 1],
       'LIC-' || g,
       DATE '2000-01-01' + ((g % 8000)::int),
       (ARRAY['Cardiology','Pediatrics','Surgery','Neurology','Internal Medicine',
              'Orthopedics','Emergency','Dermatology'])[(g % 8)::int + 1]
FROM generate_series(1, 20000) AS g;

INSERT INTO public.rooms (id, room_number, type, floor, capacity)
SELECT g, 'R-' || lpad(g::text, 4, '0'),
       (ARRAY['General','Surgical','ICU','Maternity'])[(g % 4)::int + 1],
       ((g - 1) % 8) + 1,
       CASE WHEN g % 4 = 2 THEN 1 ELSE 2 END
FROM generate_series(1, 1000) AS g;

INSERT INTO public.appointments (id, patient_id, doctor_id, scheduled_at, status, notes)
SELECT g,
       ((g - 1) % 500000) + 1,
       ((g - 1) % 20000) + 1,
       TIMESTAMP '2020-01-01' + ((g % 2200)::int * INTERVAL '1 day')
                              + ((g % 480)::int * INTERVAL '1 minute'),
       CASE WHEN g % 10 < 6 THEN 'active'
            WHEN g % 10 < 8 THEN 'completed'
            ELSE 'cancelled' END,
       NULL
FROM generate_series(1, 1000000) AS g;

INSERT INTO public.diagnoses (id, appointment_id, icd_code, description, severity)
SELECT g, g,
       (ARRAY['J18.9','I10','E11.9','J45.9','M54.5'])[(g % 5)::int + 1],
       'Synthetic diagnosis ' || g,
       (ARRAY['low','medium','high'])[(g % 3)::int + 1]
FROM generate_series(1, 1000000) AS g;

INSERT INTO public.prescriptions (id, appointment_id, drug_name, dosage, duration_days)
SELECT g, g,
       (ARRAY['Paracetamol','Amoxicillin','Metformin','Atorvastatin','Ibuprofen'])[(g % 5)::int + 1],
       (ARRAY['500 mg','250 mg','850 mg','20 mg'])[(g % 4)::int + 1],
       ((g % 30) + 1)::int
FROM generate_series(1, 800000) AS g;

INSERT INTO public.lab_results (id, patient_id, test_name, value, unit, taken_at, result_at)
SELECT g,
       ((g - 1) % 500000) + 1,
       (ARRAY['Blood Glucose','CBC','Cholesterol','Creatinine','Hemoglobin'])[(g % 5)::int + 1],
       (50 + (g % 200))::numeric(12,3),
       CASE WHEN g % 5 = 0 THEN 'mg/dL' ELSE 'unit' END,
       TIMESTAMP '2019-01-01' + ((g % 1825)::int * INTERVAL '1 day')
                              + ((g % 1440)::int * INTERVAL '1 minute'),
       TIMESTAMP '2019-01-01' + ((g % 1825)::int * INTERVAL '1 day')
                              + ((g % 1440)::int * INTERVAL '1 minute')
                              + INTERVAL '2 hours'
FROM generate_series(1, 1500000) AS g;

INSERT INTO public.admissions (id, patient_id, room_id, admitted_at, discharged_at)
SELECT g,
       ((g - 1) % 500000) + 1,
       ((g - 1) % 1000) + 1,
       TIMESTAMP '2020-01-01' + ((g % 1800)::int * INTERVAL '1 day'),
       CASE WHEN g % 7 = 0 THEN NULL
            ELSE TIMESTAMP '2020-01-01' + ((g % 1800)::int * INTERVAL '1 day') + INTERVAL '3 days'
       END
FROM generate_series(1, 100000) AS g;

INSERT INTO public.billing (id, appointment_id, amount, discount, paid_at, payment_method)
SELECT g, g,
       (100 + (g % 5000))::numeric(12,2),
       (g % 100)::numeric(12,2),
       CASE WHEN g % 20 = 0 THEN NULL
            ELSE TIMESTAMP '2020-01-01' + ((g % 2200)::int * INTERVAL '1 day')
       END,
       (ARRAY['Cash','Card','Insurance','Transfer'])[(g % 4)::int + 1]
FROM generate_series(1, 1000000) AS g;


-- Synchronize identity sequences after inserting explicit IDs.
SELECT setval(pg_get_serial_sequence('public.patients','id'), (SELECT max(id) FROM public.patients));
SELECT setval(pg_get_serial_sequence('public.doctors','id'), (SELECT max(id) FROM public.doctors));
SELECT setval(pg_get_serial_sequence('public.rooms','id'), (SELECT max(id) FROM public.rooms));
SELECT setval(pg_get_serial_sequence('public.appointments','id'), (SELECT max(id) FROM public.appointments));
SELECT setval(pg_get_serial_sequence('public.diagnoses','id'), (SELECT max(id) FROM public.diagnoses));
SELECT setval(pg_get_serial_sequence('public.prescriptions','id'), (SELECT max(id) FROM public.prescriptions));
SELECT setval(pg_get_serial_sequence('public.lab_results','id'), (SELECT max(id) FROM public.lab_results));
SELECT setval(pg_get_serial_sequence('public.admissions','id'), (SELECT max(id) FROM public.admissions));
SELECT setval(pg_get_serial_sequence('public.billing','id'), (SELECT max(id) FROM public.billing));

-- Refresh planner statistics before evaluating plans.
ANALYZE public.patients;
ANALYZE public.doctors;
ANALYZE public.rooms;
ANALYZE public.appointments;
ANALYZE public.diagnoses;
ANALYZE public.prescriptions;
ANALYZE public.lab_results;
ANALYZE public.admissions;
ANALYZE public.billing;
