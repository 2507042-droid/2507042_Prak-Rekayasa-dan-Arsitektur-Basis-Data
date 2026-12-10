-- ==========================================================
-- TUGAS TERSTRUKTUR: OPTIMASI REKAP NILAI MAHASISWA
-- ==========================================================

-- 1. Bersihkan objek lama jika sudah ada
DROP MATERIALIZED VIEW IF EXISTS mv_rekap_ipk_jurusan;
DROP VIEW IF EXISTS v_rekap_ipk_jurusan;
DROP TABLE IF EXISTS grade_report, course, student CASCADE;

-- 2. Buat Tabel Dasar (student, course, grade_report)
CREATE TABLE student (
    student_id VARCHAR(10) PRIMARY KEY,
    student_name VARCHAR(100) NOT NULL,
    major VARCHAR(20) NOT NULL,
    cohort_year INT NOT NULL
);

CREATE TABLE course (
    course_id VARCHAR(10) PRIMARY KEY,
    course_name VARCHAR(100) NOT NULL,
    credits INT NOT NULL
);

CREATE TABLE grade_report (
    report_id SERIAL PRIMARY KEY,
    student_id VARCHAR(10) REFERENCES student(student_id),
    course_id VARCHAR(10) REFERENCES course(course_id),
    semester VARCHAR(20) NOT NULL,
    grade_point NUMERIC(3,2) NOT NULL
);

-- 3. Isi Data Simulasi (1.000 student, 50 course, 50.000 grade_report)
-- Menggunakan nilai 'cs' huruf kecil pada kolom major sesuai filter pada modul
INSERT INTO student (student_id, student_name, major, cohort_year)
SELECT
    'S' || LPAD(i::text, 4, '0'),
    'Mahasiswa ' || i,
    CASE (i % 5)
        WHEN 0 THEN 'cs'
        WHEN 1 THEN 'is'
        WHEN 2 THEN 'it'
        WHEN 3 THEN 'se'
        ELSE 'ds'
    END,
    2022 + (i % 4)
FROM generate_series(1, 1000) AS i;

INSERT INTO course (course_id, course_name, credits)
SELECT
    'C' || LPAD(i::text, 3, '0'),
    'Mata Kuliah ' || i,
    2 + (i % 3)
FROM generate_series(1, 50) AS i;

INSERT INTO grade_report (student_id, course_id, semester, grade_point)
SELECT
    'S' || LPAD(((i % 1000) + 1)::text, 4, '0'),
    'C' || LPAD(((i % 50) + 1)::text, 3, '0'),
    CASE (i % 4)
        WHEN 0 THEN '2024/2025-1'
        WHEN 1 THEN '2024/2025-2'
        WHEN 2 THEN '2025/2026-1'
        ELSE '2025/2026-2'
    END,
    ROUND((2.00 + ((i % 201) / 100.0))::numeric, 2)
FROM generate_series(1, 50000) AS i;

-- Perbarui statistik Query Planner PostgreSQL
ANALYZE student;
ANALYZE course;
ANALYZE grade_report;

-- 4. Buat Standard View (v_rekap_ipk_jurusan)
CREATE VIEW v_rekap_ipk_jurusan AS
SELECT
    s.major,
    gr.semester,
    COUNT(gr.report_id) AS jumlah_nilai,
    ROUND(AVG(gr.grade_point), 2) AS rata_rata_ipk
FROM student s
JOIN grade_report gr ON s.student_id = gr.student_id
JOIN course c ON gr.course_id = c.course_id
GROUP BY s.major, gr.semester;

-- 5. Ukur Baseline Kinerja (Ambil Screenshot Hasil Ini)
EXPLAIN ANALYZE
SELECT * FROM v_rekap_ipk_jurusan WHERE major = 'cs';

-- 6. Optimasi dengan Materialized View & Index pada kolom major
CREATE MATERIALIZED VIEW mv_rekap_ipk_jurusan AS
SELECT
    s.major,
    gr.semester,
    COUNT(gr.report_id) AS jumlah_nilai,
    ROUND(AVG(gr.grade_point), 2) AS rata_rata_ipk
FROM student s
JOIN grade_report gr ON s.student_id = gr.student_id
JOIN course c ON gr.course_id = c.course_id
GROUP BY s.major, gr.semester;

CREATE INDEX idx_mv_rekap_ipk_major ON mv_rekap_ipk_jurusan(major);
ANALYZE mv_rekap_ipk_jurusan;

-- 7. Ukur Kinerja Setelah Optimasi (Ambil Screenshot Hasil Ini)
EXPLAIN ANALYZE
SELECT * FROM mv_rekap_ipk_jurusan WHERE major = 'cs';
