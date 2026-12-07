-- schedule-service: Winter session (Dec 2026 - Jan 2027) class slots, and flips which term is "current"
-- so /today, /week and /dashboard/today resolve classes for the present date instead of returning empty
-- (the seeded q1-2026 term ended Oct 23, 2026, well before "now"; q2-2026 already spans Oct 26, 2026 -
-- Jan 15, 2027 and was just sitting unused with is_current=false).
-- Adds one new class_session per new winter course (see enrollment-service V3__winter_seed.sql for the
-- matching course catalog entries); together these seven slots cover every day of the week (Mon-Sun) so
-- any day between Dec 6 and Dec 19, 2026 shows at least one class.

UPDATE term SET is_current = false WHERE id = 'q1-2026';
UPDATE term SET is_current = true  WHERE id = 'q2-2026';

INSERT INTO class_session (id, course_id, term_id, days, start_time, end_time, start_date, end_date) VALUES (27, 'ap-calc-winter', 'q2-2026', '["Mon", "Wed"]'::jsonb, '09:00:00', '10:00:00', '2026-12-01', '2027-01-15');
INSERT INTO class_session (id, course_id, term_id, days, start_time, end_time, start_date, end_date) VALUES (28, 'chem-winter-lab', 'q2-2026', '["Tue", "Thu"]'::jsonb, '10:00:00', '11:00:00', '2026-12-01', '2027-01-15');
INSERT INTO class_session (id, course_id, term_id, days, start_time, end_time, start_date, end_date) VALUES (29, 'physics-winter-seminar', 'q2-2026', '["Mon", "Wed"]'::jsonb, '13:00:00', '14:00:00', '2026-12-01', '2027-01-15');
INSERT INTO class_session (id, course_id, term_id, days, start_time, end_time, start_date, end_date) VALUES (30, 'creative-writing-winter', 'q2-2026', '["Tue", "Thu"]'::jsonb, '11:00:00', '12:00:00', '2026-12-01', '2027-01-15');
INSERT INTO class_session (id, course_id, term_id, days, start_time, end_time, start_date, end_date) VALUES (31, 'cs-winter-project', 'q2-2026', '["Fri"]'::jsonb, '13:00:00', '14:00:00', '2026-12-01', '2027-01-15');
INSERT INTO class_session (id, course_id, term_id, days, start_time, end_time, start_date, end_date) VALUES (32, 'bio-winter-field', 'q2-2026', '["Sat"]'::jsonb, '10:00:00', '11:00:00', '2026-12-01', '2027-01-15');
INSERT INTO class_session (id, course_id, term_id, days, start_time, end_time, start_date, end_date) VALUES (33, 'math-winter-enrichment', 'q2-2026', '["Sun"]'::jsonb, '10:00:00', '11:00:00', '2026-12-01', '2027-01-15');
SELECT setval(pg_get_serial_sequence('class_session', 'id'), COALESCE((SELECT max(id) FROM class_session), 0) + 1, false);
