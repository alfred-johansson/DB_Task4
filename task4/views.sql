CREATE VIEW  BasicInformation AS
SELECT idnr, Students.name, login, Students.program, branch
FROM Students FULL OUTER JOIN StudentBranches ON (Students.idnr = StudentBranches.student);

CREATE VIEW FinishedCourses AS
SELECT student, course, Courses.name AS courseName, grade, credits 
FROM Taken JOIN Courses ON (Taken.course = Courses.code);

CREATE VIEW Registrations AS
(SELECT student, course, 'registered' AS status
FROM Registered)
UNION ALL 
(SELECT student, course, 'waiting' AS status
FROM WaitingList);

CREATE VIEW PassedCourses AS
SELECT student, course, credits
FROM Taken, Courses WHERE grade IN ('3','4','5') AND (Courses.code = Taken.course);

CREATE VIEW UnreadMandatory AS
((SELECT idnr AS student, course
FROM Students, MandatoryProgram
WHERE (Students.program = MandatoryProgram.program))
UNION
(SELECT student, course
FROM StudentBranches, MandatoryBranch
WHERE (StudentBranches.program = MandatoryBranch.program) AND (StudentBranches.branch = MandatoryBranch.branch)))
EXCEPT (SELECT student, course
        FROM PassedCourses);

CREATE VIEW TotalCredits AS
SELECT student, SUM(credits) AS "totalcredits"
FROM PassedCourses
GROUP BY (student);


CREATE VIEW PathToGraduation AS
WITH    MandatoryLeft AS
                (SELECT student, COALESCE(COUNT(*), 0 ) AS "mandatoryleft"
                FROM UnreadMandatory
                GROUP BY student),
        MathCredits AS 
                (SELECT student, SUM(credits) AS "mathcredits"
                FROM Classified, PassedCourses
                WHERE (Classified.course = PassedCourses.course) AND (Classified.classification = 'math')
                GROUP BY (student)),
        SeminarCourses AS
                (SELECT student, COUNT(*) AS "seminarcourses"
                FROM Classified, PassedCourses
                WHERE (Classified.course = PassedCourses.course) AND (Classified.classification = 'seminar')
                GROUP BY (student)),
        RecommendedCourses AS
                (SELECT PassedCourses.student, PassedCourses.course, credits AS "recommendedcredits"
                FROM PassedCourses, RecommendedBranch, StudentBranches
                WHERE (PassedCourses.student = StudentBranches.student) 
                AND (RecommendedBranch.program = StudentBranches.program) 
                AND (RecommendedBranch.branch = StudentBranches.branch) 
                AND (PassedCourses.course = RecommendedBranch.course)),
        PassedMandatory AS
                ((SELECT student
                FROM PassedCourses, MandatoryProgram
                WHERE (PassedCourses.course = MandatoryProgram.course))
                INTERSECT 
                (SELECT student
                FROM PassedCourses, MandatoryBranch
                WHERE (PassedCourses.course = MandatoryBranch.course)))
SELECT Students.idnr AS "student", 
        COALESCE(totalCredits, 0) AS "totalcredits", 
        COALESCE(mandatoryleft, 0) AS "mandatoryleft", 
        COALESCE(mathcredits, 0) AS "mathcredits",
        COALESCE(seminarcourses, 0) AS "seminarcourses",
        (COALESCE(recommendedcredits, 0) >= 10
        AND COALESCE(mathcredits, 0) >= 20 
        AND COALESCE(seminarcourses, 0) > 0
        AND COALESCE(mandatoryleft, 0) = 0) AS "qualified"
FROM Students LEFT OUTER JOIN TotalCredits ON (Students.idnr = TotalCredits.student)
     LEFT OUTER JOIN MandatoryLeft ON (Students.idnr = MandatoryLeft.student)
     LEFT OUTER JOIN MathCredits ON (Students.idnr = MathCredits.student)
     LEFT OUTER JOIN SeminarCourses ON (Students.idnr = SeminarCourses.student)
     LEFT OUTER JOIN RecommendedCourses ON (Students.idnr = RecommendedCourses.student)
     LEFT OUTER JOIN PassedMandatory ON (Students.idnr = PassedMandatory.student)
     LEFT OUTER JOIN BasicInformation ON (Students.idnr = BasicInformation.idnr);
     
     

CREATE VIEW warnOverfull AS WITH
RegisteredStudents AS
        (SELECT course, COUNT(*) AS "students"
        FROM Registered
        GROUP BY (course))
SELECT course
FROM LimitedCourses, RegisteredStudents
WHERE (LimitedCourses.code = RegisteredStudents.course AND RegisteredStudents.students > LimitedCourses.capacity)
GROUP BY (course);


CREATE VIEW warnFull AS WITH
RegisteredStudents AS
        (SELECT course, COUNT(*) AS "students"
        FROM Registered
        GROUP BY (course))
SELECT course
FROM LimitedCourses, RegisteredStudents
WHERE (LimitedCourses.code = RegisteredStudents.course AND RegisteredStudents.students >= LimitedCourses.capacity)
GROUP BY (course);

CREATE VIEW warnRecMand AS
SELECT RecommendedBranch.course, RecommendedBranch.program 
FROM RecommendedBranch, MandatoryProgram
WHERE (MandatoryProgram.course = RecommendedBranch.course AND MandatoryProgram.program = RecommendedBranch.program);

CREATE VIEW fullfillPrerequisites AS WITH 
        numerOfPrerequisites AS (
        SELECT course, COUNT(*) AS "total" FROM Prerequisites
        GROUP BY course),
        readPrerequisites AS (
        SELECT student, Prerequisites.course, Prerequisites.prerequisites
        FROM Taken
        LEFT OUTER JOIN Prerequisites ON (Taken.course = Prerequisites.prerequisites AND Taken.grade != 'U')),
        numberOfTakenPrerequisites AS (
        SELECT student , course, COUNT(*)
        FROM readPrerequisites
        GROUP BY (student, course))

        (SELECT student, numerOfPrerequisites.course
        FROM numerOfPrerequisites 
        JOIN numberOfTakenPrerequisites ON (numerOfPrerequisites.course = numberOfTakenPrerequisites.course AND count = total)
);