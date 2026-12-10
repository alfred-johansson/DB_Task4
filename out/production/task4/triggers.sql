
CREATE FUNCTION reg_check() RETURNS trigger AS $$
    DECLARE cnt INT;
    BEGIN
        SELECT COUNT(*) + 1 INTO cnt FROM WaitingList WHERE course = NEW.course;

        IF EXISTS (SELECT * FROM Registrations WHERE NEW.course = course AND NEW.student = student) THEN
            RAISE EXCEPTION 'Failure: Already registered or in waiting list';
        END IF;
        
        IF NOT EXISTS (SELECT * FROM fullfillPrerequisites WHERE (NEW.course = course AND NEW.student = student) OR NEW.course != course) THEN
            RAISE EXCEPTION 'Failure: Student has not passed all the prerequisite courses';
        END IF;
        IF EXISTS (SELECT * FROM PassedCourses WHERE (NEW.course = course AND NEW.student = student)) THEN
            RAISE EXCEPTION  'Failure: Student has passed course';
        END IF;

        IF EXISTS (SELECT * FROM warnFull WHERE NEW.course = course) THEN
            INSERT INTO WaitingList(student, course, position ) VALUES(NEW.student, NEW.course, cnt);
            RETURN NEW;
        END IF;

        INSERT INTO Registered (student, course) VALUES (NEW.student, NEW.course);
        RETURN NEW;
    END;
$$ LANGUAGE plpgsql;



CREATE TRIGGER reg_check INSTEAD OF INSERT ON Registrations
    FOR EACH ROW EXECUTE PROCEDURE reg_check(); 


-----------------------------------------------------------------------------------------------------------------------------------


CREATE FUNCTION unreg_check() RETURNS trigger AS $$
    DECLARE cnt INT;
    DECLARE temp_student CHAR(10);
    DECLARE cnt2 INT;
    BEGIN
        SELECT COUNT(*) - 1  INTO cnt2 FROM WaitingList WHERE course = NEW.course;

        SELECT position INTO cnt FROM WaitingList WHERE student = OLD.student AND OLD.course = course;
        SELECT student INTO temp_student FROM WaitingList WHERE position = 1 AND course = OLD.course;

        IF NOT EXISTS (SELECT * FROM Registrations WHERE student = OLD.student AND course = OLD.course) THEN
            RAISE EXCEPTION 'Failure: Student not registerd or in waitinglist';
        END IF;

        IF NOT EXISTS (SELECT course FROM WaitingList WHERE course = OLD.course ) THEN
            DELETE FROM Registered WHERE (student = OLD.student AND course = OLD.course);
            RETURN OLD;
        END IF;

        IF EXISTS (SELECT * FROM WaitingList WHERE student = OLD.student AND OLD.course = course ) THEN                 
                DELETE FROM WaitingList WHERE student = OLD.student AND OLD.course = course;
                UPDATE WaitingList SET position = position -1 
                    WHERE course = OLD.course AND position > cnt;  
        END IF;

       
        IF EXISTS(SELECT * FROM warnOverfull WHERE course = OLD.course) THEN    
            DELETE FROM Registered WHERE (student = OLD.student AND course = OLD.course);
            RETURN OLD;
        END IF;

        IF EXISTS (SELECT * FROM Registered WHERE student = OLD.student AND course = OLD.course) THEN
            DELETE FROM Registered WHERE (student = OLD.student AND course = OLD.course);
            DELETE FROM WaitingList WHERE student = temp_student AND course = OLD.course;
            INSERT INTO Registered(student, course) VALUES (temp_student, OLD.course);
            
            UPDATE WaitingList SET position = position -1 
                WHERE course = OLD.course AND position > cnt2;  
            RETURN OLD;
        END IF;

        DELETE FROM Registered WHERE (student = OLD.student AND course = OLD.course);

        
        RETURN OLD;
    END;
$$ LANGUAGE plpgsql;


CREATE TRIGGER unreg_check INSTEAD OF DELETE ON Registrations
    FOR EACH ROW EXECUTE PROCEDURE unreg_check();

-------------------------------------------------------------------------------------------------------------------------------------

CREATE FUNCTION insertCourse_check() RETURNS trigger AS $$
    BEGIN

        IF EXISTS (SELECT * FROM MandatoryBranch JOIN RecommendedBranch 
        ON (MandatoryBranch.program = RecommendedBranch.program 
        AND MandatoryBranch.branch = RecommendedBranch.branch
        AND MandatoryBranch.course = RecommendedBranch.course)) THEN
        RAISE EXCEPTION 'Course can not be recommended and mandatory for the same branch and program';
        END IF;

        IF EXISTS (SELECT * FROM MandatoryProgram JOIN MandatoryBranch
        ON (MandatoryBranch.program = MandatoryProgram.program
        AND MandatoryBranch.course = MandatoryProgram.course)) THEN
        RAISE EXCEPTION 'Course can not be mandatory for both program and branch for the same program';
        END IF;

        IF EXISTS (SELECT * FROM MandatoryProgram JOIN RecommendedBranch
        ON (RecommendedBranch.program = MandatoryProgram.program
        AND MandatoryProgram.course = RecommendedBranch.course)) THEN
        RAISE EXCEPTION 'Course can not be mandatory and recommended for the same program';
        END IF;

        RETURN NEW;

    END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER insertCourse_check AFTER INSERT OR UPDATE ON RecommendedBranch
    FOR EACH ROW EXECUTE PROCEDURE insertCourse_check();

CREATE TRIGGER insertCourse_check AFTER INSERT OR UPDATE ON MandatoryBranch
    FOR EACH ROW EXECUTE PROCEDURE insertCourse_check();

CREATE TRIGGER insertCourse_check AFTER INSERT OR UPDATE ON MandatoryProgram
    FOR EACH ROW EXECUTE PROCEDURE insertCourse_check();
