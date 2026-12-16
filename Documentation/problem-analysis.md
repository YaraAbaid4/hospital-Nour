# Problem Analysis — AlNour General Hospital

Source: *AlNour General Hospital — System Performance Report*, April 2024 (course project brief).

The report requires at least ten issues and a minimum mix of five regular, three composite, and two partial indexes. The ten entries below map each reported access pattern to one proposed index. The index choices are hypotheses until tested against the actual database and its data distribution.

## 1. Reception — patient name lookup

- **Problem:** Reception staff repeatedly locate patient files by name. The report says this is the most common daily lookup, so a B-tree index on `patients.name` is the direct candidate.
- **Supporting quote:** “Her staff said they always search for patients the same way — they type the patient's name.”
- **Index:** `idx_patients_name` — regular, `patients(name)`.
- **Test:** `WHERE name = 'Patient 100'` (see test 1).

## 2. Patient history — appointments by patient and date

- **Problem:** Clinicians open a patient's visit history for nearly every encounter. Filtering by patient and ordering the matching visits by scheduled time is supported by a composite index with patient_id first.
- **Supporting quote:** “Every single department, every single encounter — the first thing anyone does is open the patient's history.”
- **Index:** `idx_appointments_patient_scheduled` — composite, `appointments(patient_id, scheduled_at DESC)`.
- **Test:** patient_id equality plus descending scheduled_at order (test 2).

## 3. Emergency — laboratory results by patient ID

- **Problem:** Emergency clinicians retrieve prior test results using the patient's ID. A regular index on `lab_results.patient_id` narrows the lookup to one patient's results.
- **Supporting quote:** “The search is always done using the patient's ID number.”
- **Index:** `idx_lab_results_patient_id` — regular, `lab_results(patient_id)`.
- **Test:** `WHERE patient_id = 100` (test 3).

## 4. Scheduling — active appointments for a doctor

- **Problem:** The scheduling screen needs upcoming/active appointments, while the report says the existing query reads old, cancelled, and completed rows too. A partial index on active appointments limits the index to the subset needed by this screen.
- **Supporting quote:** “The scheduling screen only shows upcoming appointments — active ones.”
- **Index:** `idx_appointments_active_doctor_time` — partial composite, `appointments(doctor_id, scheduled_at) WHERE status = 'active'`.
- **Test:** doctor, active status, and date range (test 4).
- **Assumption to verify:** The report uses “active” as a business description, not an explicit database enum/value. Confirm the exact `appointments.status` value in the preflight query and update both index and test if necessary.

## 5. Admissions — rooms by type and floor

- **Problem:** Admissions staff always provide room type and floor together. A composite index on those two equality predicates matches the reported search pattern.
- **Supporting quote:** “Staff always search for rooms using two things at the same time: the type of room ... and the floor it is on.”
- **Index:** `idx_rooms_type_floor` — composite, `rooms(type, floor)`.
- **Test:** `WHERE type = 'ICU' AND floor = 2` (test 5).

## 6. Laboratory — test name and time range

- **Problem:** Doctors request results for a specific test over a time period. The composite index places the test equality column first and the timestamp range column second.
- **Supporting quote:** “They always give two things: the name of the test and the time period they want.”
- **Index:** `idx_lab_results_test_taken` — composite, `lab_results(test_name, taken_at DESC)`.
- **Test:** test name equality plus taken_at range (test 6).

## 7. Pharmacy — prescriptions by drug

- **Problem:** Pharmacy staff repeatedly search prescriptions containing a named drug. A regular index on `prescriptions.drug_name` supports this lookup.
- **Supporting quote:** “Her team regularly needs to search for all prescriptions that contain a specific drug name.”
- **Index:** `idx_prescriptions_drug_name` — regular, `prescriptions(drug_name)`.
- **Test:** `WHERE drug_name = 'Paracetamol'` (test 7).

## 8. Finance — cases by diagnosis code

- **Problem:** The insurance report selects cases matching a diagnosis code. A regular index on `diagnoses.icd_code` targets that equality search.
- **Supporting quote:** “The search is simple — find all cases with this diagnosis code.”
- **Index:** `idx_diagnoses_icd_code` — regular, `diagnoses(icd_code)`.
- **Test:** `WHERE icd_code = 'J18.9'` (test 8).

## 9. Human Resources — doctors by specialty

- **Problem:** HR and clinic teams frequently find doctors by specialty. A regular index on `doctors.specialty` supports the specialty lookup.
- **Supporting quote:** “The system is slow when searching for doctors by their specialty.”
- **Index:** `idx_doctors_specialty` — regular, `doctors(specialty)`.
- **Test:** `WHERE specialty = 'Cardiology'` (test 9).

## 10. Finance — unpaid bills

- **Problem:** The monthly report needs only unpaid bills, which the report says are a small fraction of billing records. A partial index with `paid_at IS NULL` avoids indexing already-paid rows; included report columns can support an index-only scan when visibility-map conditions permit.
- **Supporting quote:** “The ones we care about — the unpaid ones — are a small fraction.”
- **Index:** `idx_billing_unpaid_appointment` — partial, `billing(paid_at) INCLUDE (id, appointment_id, amount, discount) WHERE paid_at IS NULL`.
- **Test:** `WHERE paid_at IS NULL` (test 10).

## Index-count compliance

| Type | Indexes | Count |
|---|---|---:|
| Regular | patients(name), lab_results(patient_id), prescriptions(drug_name), diagnoses(icd_code), doctors(specialty) | 5 |
| Composite | appointments(patient_id, scheduled_at), rooms(type, floor), lab_results(test_name, taken_at) | 3 |
| Partial | appointments(doctor_id, scheduled_at) WHERE status='active'; billing(appointment_id) WHERE paid_at IS NULL | 2 |

## Important technical limitations and validation

1. The report also describes a laboratory archive rule: users query only the latest year while older results are held in a separate archive. A fixed-date partial index is a possible implementation, but it needs the actual archive cutoff and overlaps the test-name/time composite index. It is documented as an alternative in the SQL script, not silently added as an eleventh index.
2. A partial-index predicate must be stable/immutable. Do not use `CURRENT_DATE - INTERVAL '1 year'` in the index predicate. Use a fixed date and maintain it deliberately, or use table partitioning/archival design if the requirement is genuinely rolling.
3. The report's Ministry city breakdown and Treasury GROUP BY payment method may scan a large portion of their tables. A simple B-tree index is not guaranteed to improve those aggregate queries; PostgreSQL may correctly choose a sequential scan.
4. The sample values in test queries (names, specialty, test, diagnosis code, room type) must be replaced with values that actually exist in the database.
5. An `Index Scan` is not guaranteed for every data size/selectivity. Capture the normal plan first. Use the diagnostic `SET enable_seqscan = off` only to confirm index eligibility, then reset it. Never claim measured speedups until actual `EXPLAIN (ANALYZE, BUFFERS)` output has been recorded.
