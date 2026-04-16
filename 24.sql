-- Билет 24: Фитнес-центр (клиенты, абонементы, тренировки, тренеры, посещения)

CREATE TABLE FitnessClient (
    IdClient INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    BirthDate DATE
);

CREATE TABLE Membership (
    IdMembership INT PRIMARY KEY IDENTITY(1,1),
    IdClient INT NOT NULL FOREIGN KEY REFERENCES FitnessClient(IdClient),
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL,
    MembershipType NVARCHAR(50) NOT NULL,  -- 'Месячный', 'Годовой'
    IsActive AS (CASE WHEN GETDATE() BETWEEN StartDate AND EndDate THEN 1 ELSE 0 END)
);

CREATE TABLE FitnessTrainer (
    IdTrainer INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Specialization NVARCHAR(100) NOT NULL
);

CREATE TABLE FitnessWorkout (
    IdWorkout INT PRIMARY KEY IDENTITY(1,1),
    WorkoutName NVARCHAR(100) NOT NULL,
    IdTrainer INT NOT NULL FOREIGN KEY REFERENCES FitnessTrainer(IdTrainer),
    WorkoutDate DATE NOT NULL,
    StartTime TIME NOT NULL,
    EndTime TIME NOT NULL,
    MaxParticipants INT NOT NULL
);

CREATE TABLE FitnessAttendance (
    IdAttendance INT PRIMARY KEY IDENTITY(1,1),
    IdClient INT NOT NULL FOREIGN KEY REFERENCES FitnessClient(IdClient),
    IdWorkout INT NOT NULL FOREIGN KEY REFERENCES FitnessWorkout(IdWorkout),
    AttendanceDate DATE NOT NULL DEFAULT GETDATE(),
    Rating INT CHECK (Rating BETWEEN 1 AND 5)
);

INSERT INTO FitnessClient (LastName, FirstName, Phone, BirthDate) VALUES
('Иванов', 'Иван', '+79161235300', '1990-03-15'),
('Петрова', 'Мария', '+79161235301', '1985-07-22'),
('Сидоров', 'Алексей', '+79161235302', '2000-01-10');

INSERT INTO Membership (IdClient, StartDate, EndDate, MembershipType) VALUES
(1, '2025-01-01', '2025-12-31', 'Годовой'),
(2, '2025-02-01', '2025-05-01', 'Месячный'),
(3, '2025-03-01', '2025-03-31', 'Месячный');

INSERT INTO FitnessTrainer (LastName, FirstName, Specialization) VALUES
('Смирнова', 'Елена', 'Фитнес'),
('Кузнецов', 'Андрей', 'Силовой тренинг');

INSERT INTO FitnessWorkout (WorkoutName, IdTrainer, WorkoutDate, StartTime, EndTime, MaxParticipants) VALUES
('Утренняя зарядка', 1, '2025-04-20', '08:00', '09:00', 20),
('Силовая тренировка', 2, '2025-04-20', '18:00', '19:30', 15),
('Йога', 1, '2025-04-21', '10:00', '11:30', 10);

INSERT INTO FitnessAttendance (IdClient, IdWorkout, AttendanceDate, Rating) VALUES
(1, 1, '2025-04-20', 5),
(2, 1, '2025-04-20', 4),
(1, 2, '2025-04-20', 5),
(3, 3, '2025-04-21', NULL);

-- Подзапрос: получить список активных абонементов (на текущую дату)
SELECT c.LastName, c.FirstName, m.StartDate, m.EndDate, m.MembershipType
FROM Membership m
JOIN FitnessClient c ON m.IdClient = c.IdClient
WHERE GETDATE() BETWEEN m.StartDate AND m.EndDate;

-- Триггер: при посещении тренировки обновляем статистику (история посещений)
CREATE TABLE AttendanceLog (
    LogId INT IDENTITY PRIMARY KEY,
    ClientId INT,
    WorkoutName NVARCHAR(100),
    AttendanceDate DATE,
    Action NVARCHAR(50),
    LogDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Attendance_Log
ON FitnessAttendance
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO AttendanceLog (ClientId, WorkoutName, AttendanceDate, Action)
    SELECT i.IdClient, w.WorkoutName, i.AttendanceDate, 'Посещение'
    FROM inserted i
    JOIN FitnessWorkout w ON i.IdWorkout = w.IdWorkout;
END;
GO

-- Процедура: обновление информации об абонементе (продление)
CREATE PROCEDURE UpdateMembership
    @IdMembership INT,
    @NewEndDate DATE
AS
BEGIN
    UPDATE Membership
    SET EndDate = @NewEndDate
    WHERE IdMembership = @IdMembership;
END;
GO

EXEC UpdateMembership @IdMembership = 2, @NewEndDate = '2025-06-01';