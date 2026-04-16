-- Билет 9: Музыкальная школа (ученики, учителя, инструменты, уроки)

CREATE TABLE MusicStudent (
    IdStudent INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL
);

CREATE TABLE MusicTeacher (
    IdTeacher INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    InstrumentSpecialization NVARCHAR(100) NOT NULL
);

CREATE TABLE Instrument (
    IdInstrument INT PRIMARY KEY IDENTITY(1,1),
    InstrumentName NVARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE Lesson (
    IdLesson INT PRIMARY KEY IDENTITY(1,1),
    IdStudent INT NOT NULL FOREIGN KEY REFERENCES MusicStudent(IdStudent),
    IdTeacher INT NOT NULL FOREIGN KEY REFERENCES MusicTeacher(IdTeacher),
    IdInstrument INT NOT NULL FOREIGN KEY REFERENCES Instrument(IdInstrument),
    LessonDate DATE NOT NULL,
    DurationMinutes INT NOT NULL CHECK (DurationMinutes > 0)
);

INSERT INTO MusicStudent (LastName, FirstName, Phone) VALUES
('Козлов', 'Дмитрий', '+79161234710'),
('Морозова', 'Анна', '+79161234711'),
('Новиков', 'Игорь', '+79161234712');

INSERT INTO MusicTeacher (LastName, FirstName, InstrumentSpecialization) VALUES
('Волкова', 'Елена', 'Фортепиано'),
('Соколов', 'Андрей', 'Гитара');

INSERT INTO Instrument (InstrumentName) VALUES
('Фортепиано'),
('Гитара'),
('Скрипка');

INSERT INTO Lesson (IdStudent, IdTeacher, IdInstrument, LessonDate, DurationMinutes) VALUES
(1, 1, 1, DATEADD(DAY, -3, GETDATE()), 60),
(2, 2, 2, DATEADD(DAY, -5, GETDATE()), 45),
(3, 1, 1, DATEADD(DAY, -10, GETDATE()), 60),
(1, 2, 2, DATEADD(DAY, -15, GETDATE()), 30);

-- Подзапрос: ученики, занимающиеся на фортепиано, и их учителя
SELECT s.LastName + ' ' + s.FirstName AS Student,
       t.LastName + ' ' + t.FirstName AS Teacher
FROM MusicStudent s
JOIN Lesson l ON s.IdStudent = l.IdStudent
JOIN MusicTeacher t ON l.IdTeacher = t.IdTeacher
WHERE l.IdInstrument = (SELECT IdInstrument FROM Instrument WHERE InstrumentName = 'Фортепиано');

-- Триггер для Lesson
CREATE TABLE LessonHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    LessonId INT,
    IdStudent INT,
    IdTeacher INT,
    IdInstrument INT,
    LessonDate DATE,
    DurationMinutes INT,
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Lesson_Audit
ON Lesson
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO LessonHistory (LessonId, IdStudent, IdTeacher, IdInstrument, LessonDate, DurationMinutes, ChangeType)
    SELECT i.IdLesson, i.IdStudent, i.IdTeacher, i.IdInstrument, i.LessonDate, i.DurationMinutes, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdLesson = i.IdLesson);
    
    INSERT INTO LessonHistory (LessonId, IdStudent, IdTeacher, IdInstrument, LessonDate, DurationMinutes, ChangeType)
    SELECT d.IdLesson, d.IdStudent, d.IdTeacher, d.IdInstrument, d.LessonDate, d.DurationMinutes, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdLesson = d.IdLesson);
    
    INSERT INTO LessonHistory (LessonId, IdStudent, IdTeacher, IdInstrument, LessonDate, DurationMinutes, ChangeType)
    SELECT d.IdLesson, d.IdStudent, d.IdTeacher, d.IdInstrument, d.LessonDate, d.DurationMinutes, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdLesson = i.IdLesson;
    
    INSERT INTO LessonHistory (LessonId, IdStudent, IdTeacher, IdInstrument, LessonDate, DurationMinutes, ChangeType)
    SELECT i.IdLesson, i.IdStudent, i.IdTeacher, i.IdInstrument, i.LessonDate, i.DurationMinutes, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdLesson = d.IdLesson;
END;
GO

-- Процедура: расписание уроков ученика на ближайшую неделю
CREATE PROCEDURE GetStudentSchedule
    @IdStudent INT,
    @Days INT = 7
AS
BEGIN
    SELECT l.LessonDate, t.LastName + ' ' + t.FirstName AS Teacher,
           i.InstrumentName, l.DurationMinutes
    FROM Lesson l
    JOIN MusicTeacher t ON l.IdTeacher = t.IdTeacher
    JOIN Instrument i ON l.IdInstrument = i.IdInstrument
    WHERE l.IdStudent = @IdStudent
      AND l.LessonDate BETWEEN GETDATE() AND DATEADD(DAY, @Days, GETDATE())
    ORDER BY l.LessonDate;
END;
GO

EXEC GetStudentSchedule @IdStudent = 1;