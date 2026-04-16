-- Билет 7: Спортивный клуб (члены клуба, тренировки, тренеры, посещения)

CREATE TABLE Member (
    IdMember INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    MembershipStart DATE NOT NULL,
    MembershipEnd DATE NOT NULL
);

CREATE TABLE Coach (
    IdCoach INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Specialization NVARCHAR(100) NOT NULL
);

CREATE TABLE Workout (
    IdWorkout INT PRIMARY KEY IDENTITY(1,1),
    NameWorkout NVARCHAR(100) NOT NULL,
    IdCoach INT NOT NULL FOREIGN KEY REFERENCES Coach(IdCoach)
);

CREATE TABLE Attendance (
    IdAttendance INT PRIMARY KEY IDENTITY(1,1),
    IdMember INT NOT NULL FOREIGN KEY REFERENCES Member(IdMember),
    IdWorkout INT NOT NULL FOREIGN KEY REFERENCES Workout(IdWorkout),
    AttendanceDate DATE NOT NULL
);

INSERT INTO Member (LastName, FirstName, Phone, MembershipStart, MembershipEnd) VALUES
('Иванов', 'Иван', '+79161234610', '2025-01-01', '2025-12-31'),
('Петрова', 'Мария', '+79161234611', '2025-02-01', '2025-11-30'),
('Сидоров', 'Алексей', '+79161234612', '2025-01-15', '2025-12-15');

INSERT INTO Coach (LastName, FirstName, Specialization) VALUES
('Смирнов', 'Олег', 'Фитнес'),
('Кузнецова', 'Анна', 'Йога');

INSERT INTO Workout (NameWorkout, IdCoach) VALUES
('Фитнес-тренировка', 1),
('Силовой тренинг', 1),
('Йога-класс', 2);

INSERT INTO Attendance (IdMember, IdWorkout, AttendanceDate) VALUES
(1, 1, DATEADD(DAY, -5, GETDATE())),
(1, 2, DATEADD(DAY, -10, GETDATE())),
(2, 1, DATEADD(DAY, -3, GETDATE())),
(2, 3, DATEADD(DAY, -7, GETDATE())),
(3, 1, DATEADD(DAY, -1, GETDATE()));

-- Подзапрос: члены клуба, посещавшие фитнес-тренировки за последний месяц
SELECT DISTINCT m.LastName + ' ' + m.FirstName AS MemberName
FROM Member m
WHERE m.IdMember IN (
    SELECT a.IdMember
    FROM Attendance a
    JOIN Workout w ON a.IdWorkout = w.IdWorkout
    WHERE w.NameWorkout LIKE '%Фитнес%'
      AND a.AttendanceDate >= DATEADD(MONTH, -1, GETDATE())
);

-- Триггер для Attendance
CREATE TABLE AttendanceHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    AttendanceId INT,
    IdMember INT,
    IdWorkout INT,
    AttendanceDate DATE,
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Attendance_Audit
ON Attendance
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO AttendanceHistory (AttendanceId, IdMember, IdWorkout, AttendanceDate, ChangeType)
    SELECT i.IdAttendance, i.IdMember, i.IdWorkout, i.AttendanceDate, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdAttendance = i.IdAttendance);
    
    INSERT INTO AttendanceHistory (AttendanceId, IdMember, IdWorkout, AttendanceDate, ChangeType)
    SELECT d.IdAttendance, d.IdMember, d.IdWorkout, d.AttendanceDate, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdAttendance = d.IdAttendance);
    
    INSERT INTO AttendanceHistory (AttendanceId, IdMember, IdWorkout, AttendanceDate, ChangeType)
    SELECT d.IdAttendance, d.IdMember, d.IdWorkout, d.AttendanceDate, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdAttendance = i.IdAttendance;
    
    INSERT INTO AttendanceHistory (AttendanceId, IdMember, IdWorkout, AttendanceDate, ChangeType)
    SELECT i.IdAttendance, i.IdMember, i.IdWorkout, i.AttendanceDate, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdAttendance = d.IdAttendance;
END;
GO

-- Процедура: статистика посещений члена клуба за последний месяц
CREATE PROCEDURE GetMemberAttendanceStats
    @IdMember INT,
    @Days INT = 30
AS
BEGIN
    SELECT COUNT(*) AS VisitCount
    FROM Attendance
    WHERE IdMember = @IdMember
      AND AttendanceDate >= DATEADD(DAY, -@Days, GETDATE());
END;
GO

EXEC GetMemberAttendanceStats @IdMember = 1;