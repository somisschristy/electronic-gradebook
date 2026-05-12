-- Grader.sql (Demo Version)
-- Database: gradebook
-- Purpose: Demonstrate an Electronic Gradebook System addressing Ms. Carter’s problems:
-- grade calculation, missing assignment tracking, struggling student identification, and reporting.

-- 1) Choose database
CREATE DATABASE IF NOT EXISTS gradebook;
USE gradebook;

-- 2) Reset tables (safe for repeat demos)
DROP TABLE IF EXISTS Grades;
DROP TABLE IF EXISTS Assignments;
DROP TABLE IF EXISTS Students;

-- 3) Create tables (same structure as your partner's, just tightened)
CREATE TABLE Students (
    student_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name  VARCHAR(50) NOT NULL
);

CREATE TABLE Assignments (
    assignment_id INT AUTO_INCREMENT PRIMARY KEY,
    assignment_name VARCHAR(100) NOT NULL,
    max_score DECIMAL(5,2) NOT NULL,
    weight   DECIMAL(5,2) NOT NULL
);

CREATE TABLE Grades (
    grade_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id INT NOT NULL,
    assignment_id INT NOT NULL,
    score DECIMAL(5,2) NULL,   -- NULL = missing / not submitted yet
    FOREIGN KEY (student_id) REFERENCES Students(student_id),
    FOREIGN KEY (assignment_id) REFERENCES Assignments(assignment_id),
    UNIQUE KEY uq_student_assignment (student_id, assignment_id)
);

-- 4) Insert 10 students
INSERT INTO Students (first_name, last_name)
VALUES 
('Isaiah',   'Anderson'),
('Emmanuel', 'Anderson'),
('Taylor',   'Morgan'),
('Reggie',   'Marley'),
('Maya',     'Johnson'),
('Aaliyah',  'Brown'),
('Noah',     'Williams'),
('Olivia',   'Jones'),
('Ethan',    'Garcia'),
('Sophia',   'Miller');

-- 5) Insert 4 assignments (weights sum to 100)
INSERT INTO Assignments (assignment_name, max_score, weight)
VALUES 
('Homework',   100, 15),
('Quiz',       100, 20),
('Project',    100, 30),
('Final Exam', 100, 35);

-- 6) Insert grades for 10 students x 4 assignments = 40 rows
-- Some scores are NULL to demonstrate missing submissions tracking.

-- Student 1: Isaiah Anderson (good)
INSERT INTO Grades (student_id, assignment_id, score) VALUES
(1,1,85),(1,2,88),(1,3,90),(1,4,84);

-- Student 2: Emmanuel Anderson (very strong)
INSERT INTO Grades (student_id, assignment_id, score) VALUES
(2,1,95),(2,2,92),(2,3,93),(2,4,96);

-- Student 3: Taylor Morgan (missing Quiz)
INSERT INTO Grades (student_id, assignment_id, score) VALUES
(3,1,78),(3,2,NULL),(3,3,80),(3,4,75);

-- Student 4: Reggie Marley (struggling)
INSERT INTO Grades (student_id, assignment_id, score) VALUES
(4,1,60),(4,2,58),(4,3,62),(4,4,55);

-- Student 5: Maya Johnson (excellent)
INSERT INTO Grades (student_id, assignment_id, score) VALUES
(5,1,98),(5,2,97),(5,3,94),(5,4,99);

-- Student 6: Aaliyah Brown (missing 2 items)
INSERT INTO Grades (student_id, assignment_id, score) VALUES
(6,1,70),(6,2,NULL),(6,3,NULL),(6,4,68);

-- Student 7: Noah Williams (average)
INSERT INTO Grades (student_id, assignment_id, score) VALUES
(7,1,80),(7,2,76),(7,3,82),(7,4,79);

-- Student 8: Olivia Jones (good, missing Project)
INSERT INTO Grades (student_id, assignment_id, score) VALUES
(8,1,88),(8,2,84),(8,3,NULL),(8,4,90);

-- Student 9: Ethan Garcia (borderline)
INSERT INTO Grades (student_id, assignment_id, score) VALUES
(9,1,72),(9,2,68),(9,3,70),(9,4,69);

-- Student 10: Sophia Miller (good)
INSERT INTO Grades (student_id, assignment_id, score) VALUES
(10,1,83),(10,2,85),(10,3,81),(10,4,87);

-- ============================================================
-- REPORTS / QUERIES FOR DEMO (Teacher Outcomes)
-- ============================================================

-- A) View all grades by student and assignment (basic gradebook view)
SELECT 
    CONCAT(s.first_name, ' ', s.last_name) AS student_name,
    a.assignment_name,
    g.score AS score
FROM Grades g
JOIN Students s ON g.student_id = s.student_id
JOIN Assignments a ON g.assignment_id = a.assignment_id
ORDER BY student_name, a.assignment_name;

-- B) Missing assignments report (submission tracking)
SELECT 
    CONCAT(s.first_name, ' ', s.last_name) AS student_name,
    a.assignment_name AS missing_assignment
FROM Grades g
JOIN Students s ON g.student_id = s.student_id
JOIN Assignments a ON g.assignment_id = a.assignment_id
WHERE g.score IS NULL
ORDER BY student_name, a.assignment_name;

-- C) Cumulative grade per student (weighted), treating missing as 0
SELECT 
    CONCAT(s.first_name, ' ', s.last_name) AS student_name,
    ROUND(SUM((COALESCE(g.score,0) / a.max_score) * a.weight), 2) AS cumulative_grade_percent
FROM Students s
JOIN Grades g ON s.student_id = g.student_id
JOIN Assignments a ON g.assignment_id = a.assignment_id
GROUP BY s.student_id
ORDER BY student_name;

-- D) Full progress report (includes letter grade)
SELECT 
    t.student_id,
    t.student_name,
    ROUND(t.cumulative_grade_percent, 2) AS cumulative_grade_percent,
    CASE
        WHEN t.cumulative_grade_percent >= 90 THEN 'A'
        WHEN t.cumulative_grade_percent >= 80 THEN 'B'
        WHEN t.cumulative_grade_percent >= 70 THEN 'C'
        WHEN t.cumulative_grade_percent >= 60 THEN 'D'
        ELSE 'F'
    END AS letter_grade
FROM (
    SELECT 
        s.student_id,
        CONCAT(s.first_name, ' ', s.last_name) AS student_name,
        SUM((COALESCE(g.score,0) / a.max_score) * a.weight) AS cumulative_grade_percent
    FROM Students s
    JOIN Grades g ON s.student_id = g.student_id
    JOIN Assignments a ON g.assignment_id = a.assignment_id
    GROUP BY s.student_id
) t
ORDER BY t.student_name;

-- E) Struggling students report (< 70%)
SELECT 
    t.student_name,
    ROUND(t.cumulative_grade_percent, 2) AS cumulative_grade_percent
FROM (
    SELECT 
        CONCAT(s.first_name, ' ', s.last_name) AS student_name,
        SUM((COALESCE(g.score,0) / a.max_score) * a.weight) AS cumulative_grade_percent
    FROM Students s
    JOIN Grades g ON s.student_id = g.student_id
    JOIN Assignments a ON g.assignment_id = a.assignment_id
    GROUP BY s.student_id
) t
WHERE t.cumulative_grade_percent < 70
ORDER BY t.cumulative_grade_percent ASC;
