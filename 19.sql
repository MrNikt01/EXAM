-- Билет 19: Образовательный портал (студенты, преподаватели, курсы, успеваемость)

CREATE TABLE PortalStudent (
    IdStudent INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Email NVARCHAR(50) UNIQUE NOT NULL,
    Phone NVARCHAR(17) UNIQUE
);

CREATE TABLE PortalTeacher (
    IdTeacher INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Email NVARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE CoursePortal (
    IdCourse INT PRIMARY KEY IDENTITY(1,1),
    CourseName NVARCHAR(100) UNIQUE NOT NULL,
    IdTeacher INT NOT NULL FOREIGN KEY REFERENCES PortalTeacher(IdTeacher),
    Credits INT NOT NULL
);

CREATE TABLE Enrollment (
    IdEnrollment INT PRIMARY KEY IDENTITY(1,1),
    IdStudent INT NOT NULL FOREIGN KEY REFERENCES PortalStudent(IdStudent),
    IdCourse INT NOT NULL FOREIGN KEY REFERENCES CoursePortal(IdCourse),
    EnrollmentDate DATE DEFAULT GETDATE(),
    Grade INT CHECK (Grade BETWEEN 2 AND 5)
);

INSERT INTO PortalStudent (LastName, FirstName, Email, Phone) VALUES
('Иванов', 'Иван', 'ivan@edu.ru', '+79161235100'),
('Петрова', 'Мария', 'maria@edu.ru', '+79161235101');

INSERT INTO PortalTeacher (LastName, FirstName, Email) VALUES
('Смирнова', 'Елена', 'elena@edu.ru'),
('Кузнецов', 'Дмитрий', 'dmitry@edu.ru');

INSERT INTO CoursePortal (CourseName, IdTeacher, Credits) VALUES
('Базы данных', 1, 4),
('Программирование на Python', 2, 5),
('Веб-технологии', 1, 3);

INSERT INTO Enrollment (IdStudent, IdCourse, EnrollmentDate, Grade) VALUES
(1, 1, '2025-02-01', 5),
(1, 2, '2025-02-01', 4),
(2, 1, '2025-02-01', 3),
(2, 3, '2025-02-10', 5);

-- Подзапрос: получение полной информации о студенте (ФИО, контакты, успеваемость)
DECLARE @StudentId INT = 1;
SELECT s.LastName, s.FirstName, s.Email, s.Phone,
       (SELECT STRING_AGG(CourseName + ':' + CAST(Grade AS VARCHAR), ', ')
        FROM Enrollment e
        JOIN CoursePortal c ON e.IdCourse = c.IdCourse
        WHERE e.IdStudent = s.IdStudent) AS Grades
FROM PortalStudent s
WHERE s.IdStudent = @StudentId;

-- Триггер для Enrollment (история изменений оценок)
CREATE TABLE EnrollmentHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    EnrollmentId INT,
    IdStudent INT,
    IdCourse INT,
    OldGrade INT,
    NewGrade INT,
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Enrollment_Grade
ON Enrollment
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO EnrollmentHistory (EnrollmentId, IdStudent, IdCourse, OldGrade, NewGrade)
    SELECT d.IdEnrollment, d.IdStudent, d.IdCourse, d.Grade, i.Grade
    FROM deleted d
    INNER JOIN inserted i ON d.IdEnrollment = i.IdEnrollment
    WHERE d.Grade != i.Grade;
END;
GO

-- Процедура: привязка преподавателя к новому курсу
CREATE PROCEDURE AssignTeacherToCourse
    @CourseName NVARCHAR(100),
    @IdTeacher INT,
    @Credits INT
AS
BEGIN
    INSERT INTO CoursePortal (CourseName, IdTeacher, Credits)
    VALUES (@CourseName, @IdTeacher, @Credits);
END;
GO

EXEC AssignTeacherToCourse @CourseName = 'Машинное обучение', @IdTeacher = 2, @Credits = 6;