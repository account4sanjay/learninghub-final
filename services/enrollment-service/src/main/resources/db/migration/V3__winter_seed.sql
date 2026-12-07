-- enrollment-service: Winter session (Dec 2026 - Jan 2027) course catalog entries, one per teacher plus a
-- second one for janderson, and student1's enrollment in all of them so the student test account has a
-- class on every day of the week in the Dec 6 - Dec 19, 2026 window. Matching meeting slots are added in
-- schedule-service V3__winter_seed.sql (its term_id='q2-2026' is flipped to the current term there).

INSERT INTO course (id, term_id, name, grade_level, teacher_username, credits, color) VALUES ('ap-calc-winter', 'q2-2026', 'Winter Calculus Lab', 'senior', 'janderson', 2, 'blue');
INSERT INTO course (id, term_id, name, grade_level, teacher_username, credits, color) VALUES ('chem-winter-lab', 'q2-2026', 'Winter Chemistry Lab', 'junior', 'ppatel', 2, 'red');
INSERT INTO course (id, term_id, name, grade_level, teacher_username, credits, color) VALUES ('physics-winter-seminar', 'q2-2026', 'Winter Physics Seminar', 'senior', 'ecarter', 2, 'purple');
INSERT INTO course (id, term_id, name, grade_level, teacher_username, credits, color) VALUES ('creative-writing-winter', 'q2-2026', 'Creative Writing Workshop', 'sophomore', 'swilson', 2, 'green');
INSERT INTO course (id, term_id, name, grade_level, teacher_username, credits, color) VALUES ('cs-winter-project', 'q2-2026', 'CS Winter Project', 'freshman', 'dlee', 2, 'orange');
INSERT INTO course (id, term_id, name, grade_level, teacher_username, credits, color) VALUES ('bio-winter-field', 'q2-2026', 'Winter Field Biology', 'freshman', 'teacher1', 2, 'teal');
INSERT INTO course (id, term_id, name, grade_level, teacher_username, credits, color) VALUES ('math-winter-enrichment', 'q2-2026', 'Weekend Math Enrichment', 'junior', 'janderson', 1, 'blue');

INSERT INTO enrollment (id, course_id, username, status, enrolled_at) VALUES (86, 'ap-calc-winter', 'student1', 'Enrolled', '2026-11-20T09:00:00');
INSERT INTO enrollment (id, course_id, username, status, enrolled_at) VALUES (87, 'chem-winter-lab', 'student1', 'Enrolled', '2026-11-20T09:00:00');
INSERT INTO enrollment (id, course_id, username, status, enrolled_at) VALUES (88, 'physics-winter-seminar', 'student1', 'Enrolled', '2026-11-20T09:00:00');
INSERT INTO enrollment (id, course_id, username, status, enrolled_at) VALUES (89, 'creative-writing-winter', 'student1', 'Enrolled', '2026-11-20T09:00:00');
INSERT INTO enrollment (id, course_id, username, status, enrolled_at) VALUES (90, 'cs-winter-project', 'student1', 'Enrolled', '2026-11-20T09:00:00');
INSERT INTO enrollment (id, course_id, username, status, enrolled_at) VALUES (91, 'bio-winter-field', 'student1', 'Enrolled', '2026-11-20T09:00:00');
INSERT INTO enrollment (id, course_id, username, status, enrolled_at) VALUES (92, 'math-winter-enrichment', 'student1', 'Enrolled', '2026-11-20T09:00:00');
SELECT setval(pg_get_serial_sequence('enrollment', 'id'), COALESCE((SELECT max(id) FROM enrollment), 0) + 1, false);
