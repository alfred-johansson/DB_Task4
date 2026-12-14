CREATE OR REPLACE VIEW studentData AS
SELECT idnr, jsonb_build_object(
  'student', idnr,
  'name', name,
    'login', login,
    'program', program,
    'branch', branch,
    'canGraduate', qualified,
    'seminarCourses', seminarcourses,
    'mathCredits',mathcredits,
    'totalCredits', totalcredits,
    'finished', COALESCE ((SELECT jsonb_agg(jsonb_build_object(
                'course',courseName,
                'grade', grade,
                'code', course,
                'credits', credits))
               FROM FinishedCourses -- You'll likely need more stuff here
               WHERE student = B.idnr)
              -- jsonb_agg has the quirk that it produces null instead of [] for empty results,
              --   so we coalesce the whole function result to an empty JSON array
              , jsonb_build_array()),
    'registered', COALESCE ((SELECT jsonb_agg(jsonb_build_object(
                'course',course,
                'code', code,
                'status', status,
                'position', position))
                         FROM Registrations JOIN Courses ON (student = B.idnr AND Registrations.course = Courses.code)
                             NATURAL LEFT JOIN WaitingList)
      ,jsonb_build_array())

  ) AS jsonData
  FROM BasicInformation B FUll OUTER JOIN PathToGraduation P ON (B.idnr = P.student);