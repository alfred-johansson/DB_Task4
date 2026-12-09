CREATE TABLE Departments ( 
    name TEXT PRIMARY KEY, 
    abbreviation TEXT NOT NULL UNIQUE
);

CREATE TABLE Programs (
    name TEXT PRIMARY KEY, 
    abbreviation TEXT NOT NULL
);

CREATE TABLE Branches (
    name TEXT NOT NULL,
    program TEXT NOT NULL,
    FOREIGN KEY (program) REFERENCES Programs(name),
    PRIMARY KEY (name,program)
); 

CREATE TABLE Students(
    idnr CHAR(10) PRIMARY KEY,
    name TEXT NOT NULL,
    login TEXT NOT NULL UNIQUE,
    program TEXT NOT NULL,
    UNIQUE (idnr, program),
    FOREIGN KEY (program) REFERENCES Programs(name)
);

CREATE TABLE ProgramIn (
    program TEXT, 
    FOREIGN KEY (program) REFERENCES Programs(name),
    department TEXT, 
    FOREIGN KEY (department) REFERENCES Departments(name), 
    PRIMARY KEY (program, department)
);

CREATE TABLE Courses(
    code CHAR(6) PRIMARY KEY,
    name TEXT NOT NULL,
    credits REAL NOT NULL,
    CHECK (credits > 0),
    department TEXT NOT NULL, 
    FOREIGN KEY (department) REFERENCES Departments(name)
);

CREATE TABLE LimitedCourses (
    code CHAR(6) PRIMARY KEY,
    FOREIGN KEY (code) REFERENCES Courses(code),
    capacity INT NOT NULL,
    CHECK (capacity > 0)
);

CREATE TABLE Classifications(
    name TEXT PRIMARY KEY
);

CREATE TABLE Classified(
    course CHAR(6),
    FOREIGN KEY (course) REFERENCES Courses(code),
    classification TEXT,
    FOREIGN KEY (classification) REFERENCES Classifications(name),
    PRIMARY KEY (course, classification)
);

CREATE TABLE StudentBranches(
    student CHAR(10) PRIMARY KEY,
    FOREIGN KEY (student, program) REFERENCES Students(idnr, program),
    branch TEXT NOT NULL,
    program TEXT NOT NULL,
    FOREIGN KEY (branch, program) REFERENCES Branches(name, program)
);

CREATE TABLE MandatoryProgram(
    course CHAR(6),
    FOREIGN KEY (course) REFERENCES Courses(code),
    program TEXT,
    FOREIGN KEY (program) REFERENCES Programs(name),
    PRIMARY KEY (course, program)
);

CREATE TABLE MandatoryBranch(
    course CHAR(6),
    FOREIGN KEY (course) REFERENCES Courses(code),
    branch TEXT,
    program TEXT,
    FOREIGN KEY (branch, program) REFERENCES Branches(name, program),
    PRIMARY KEY (course, branch, program)
);

CREATE TABLE RecommendedBranch(
    course CHAR(6),
    FOREIGN KEY (course) REFERENCES Courses(code),
    branch TEXT,
    program TEXT,
    FOREIGN KEY (branch, program) REFERENCES Branches(name, program),
    PRIMARY KEY (course, branch, program)
);

CREATE TABLE Taken(
    student CHAR(10),
    FOREIGN KEY (student) REFERENCES Students(idnr),
    course CHAR(6),
    FOREIGN KEY (course) REFERENCES Courses(code),
    grade CHAR(1) NOT NULL,
    CHECK (grade IN ('U', '3', '4', '5')),
    PRIMARY KEY (student, course)
);

CREATE TABLE Registered(
    student CHAR(10),
    FOREIGN KEY (student) REFERENCES Students(idnr),
    course CHAR(6),
    FOREIGN KEY (course) REFERENCES Courses(code),
    PRIMARY KEY (student, course)
);

CREATE TABLE WaitingList(
    student CHAR(10),
    FOREIGN KEY (student) REFERENCES Students(idnr),
    course CHAR(6),
    FOREIGN KEY (course) REFERENCES LimitedCourses(code),
    position INT NOT NULL,
    CHECK (position > 0),
    UNIQUE (course, position),
    PRIMARY KEY (student, course)
);

CREATE TABLE Prerequisites (
    course CHAR(6), 
    FOREIGN KEY (course) REFERENCES Courses(code),
    prerequisites CHAR(6), 
    FOREIGN KEY (prerequisites) REFERENCES Courses(code),
    PRIMARY KEY (course, prerequisites)
);