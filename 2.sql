-- Билет 2: Университет (студенты, преподаватели, курсы, оценки)

-- 1. Создание таблиц
CREATE TABLE Student (
    IdStudent INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    MiddleName NVARCHAR(75),
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    Email NVARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE Teacher (
    IdTeacher INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    MiddleName NVARCHAR(75),
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    Email NVARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE Course (
    IdCourse INT PRIMARY KEY IDENTITY(1,1),
    NameCourse NVARCHAR(100) UNIQUE NOT NULL,
    IdTeacher INT NOT NULL FOREIGN KEY REFERENCES Teacher(IdTeacher)
);

CREATE TABLE Exam (
    IdExam INT PRIMARY KEY IDENTITY(1,1),
    IdStudent INT NOT NULL FOREIGN KEY REFERENCES Student(IdStudent),
    IdCourse INT NOT NULL FOREIGN KEY REFERENCES Course(IdCourse),
    ExamDate DATE NOT NULL,
    Grade INT NOT NULL CHECK (Grade BETWEEN 2 AND 5)
);

-- 2. Заполнение данными
INSERT INTO Student (LastName, FirstName, MiddleName, Phone, Email) VALUES
('Иванов', 'Иван', 'Иванович', '+79161234567', 'ivanov@uni.ru'),
('Петрова', 'Ольга', 'Сергеевна', '+79161234568', 'petrova@uni.ru'),
('Сидоров', 'Алексей', 'Владимирович', '+79161234569', 'sidorov@uni.ru');

INSERT INTO Teacher (LastName, FirstName, MiddleName, Phone, Email) VALUES
('Смирнова', 'Елена', 'Николаевна', '+79161234570', 'smirnova@uni.ru'),
('Кузнецов', 'Дмитрий', 'Андреевич', '+79161234571', 'kuznetsov@uni.ru');

INSERT INTO Course (NameCourse, IdTeacher) VALUES
('Математика', 1),
('Физика', 2),
('Программирование', 1);

INSERT INTO Exam (IdStudent, IdCourse, ExamDate, Grade) VALUES
(1, 1, '2025-03-15', 5),
(1, 2, '2025-03-20', 4),
(2, 1, '2025-03-15', 3),
(2, 3, '2025-03-22', 5),
(3, 1, '2025-03-15', 4),
(3, 2, '2025-03-20', 5);

-- 3. Подзапрос: студенты, сдавшие Математику выше среднего балла по этому курсу
SELECT s.LastName + ' ' + s.FirstName + ISNULL(' ' + s.MiddleName, '') AS FullName
FROM Student s
JOIN Exam e ON s.IdStudent = e.IdStudent
JOIN Course c ON e.IdCourse = c.IdCourse
WHERE c.NameCourse = 'Математика'
  AND e.Grade > (
    SELECT AVG(Grade)
    FROM Exam
    WHERE IdCourse = c.IdCourse
);

-- 4. Триггер с историей для Exam
CREATE TABLE ExamHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    ExamId INT,
    IdStudent INT,
    IdCourse INT,
    ExamDate DATE,
    Grade INT,
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE(),
    ChangedBy NVARCHAR(100) DEFAULT SUSER_NAME()
);
GO

CREATE TRIGGER trg_Exam_Audit
ON Exam
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO ExamHistory (ExamId, IdStudent, IdCourse, ExamDate, Grade, ChangeType)
    SELECT i.IdExam, i.IdStudent, i.IdCourse, i.ExamDate, i.Grade, 'INSERT'
    FROM inserted i
    WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdExam = i.IdExam);
    
    INSERT INTO ExamHistory (ExamId, IdStudent, IdCourse, ExamDate, Grade, ChangeType)
    SELECT d.IdExam, d.IdStudent, d.IdCourse, d.ExamDate, d.Grade, 'DELETE'
    FROM deleted d
    WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdExam = d.IdExam);
    
    INSERT INTO ExamHistory (ExamId, IdStudent, IdCourse, ExamDate, Grade, ChangeType)
    SELECT d.IdExam, d.IdStudent, d.IdCourse, d.ExamDate, d.Grade, 'UPDATE_OLD'
    FROM deleted d
    INNER JOIN inserted i ON d.IdExam = i.IdExam;
    
    INSERT INTO ExamHistory (ExamId, IdStudent, IdCourse, ExamDate, Grade, ChangeType)
    SELECT i.IdExam, i.IdStudent, i.IdCourse, i.ExamDate, i.Grade, 'UPDATE_NEW'
    FROM inserted i
    INNER JOIN deleted d ON i.IdExam = d.IdExam;
END;
GO

-- 5. Процедура: оценки студента за последний семестр (180 дней)
CREATE PROCEDURE GetStudentGradesLastSemester
    @IdStudent INT,
    @SemesterDays INT = 180
AS
BEGIN
    SELECT c.NameCourse, e.Grade, e.ExamDate
    FROM Exam e
    JOIN Course c ON e.IdCourse = c.IdCourse
    WHERE e.IdStudent = @IdStudent
      AND e.ExamDate >= DATEADD(DAY, -@SemesterDays, GETDATE())
    ORDER BY e.ExamDate DESC;
END;
GO

-- Проверка процедуры
EXEC GetStudentGradesLastSemester @IdStudent = 1;