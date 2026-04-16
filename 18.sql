-- Билет 18: Медицинская клиника (пациенты, врачи, расписание, приёмы, истории болезней)

CREATE TABLE ClinicPatient (
    IdPatient INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    BirthDate DATE NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    Snils NVARCHAR(14) UNIQUE
);

CREATE TABLE ClinicDoctor (
    IdDoctor INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Specialization NVARCHAR(100) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL
);

CREATE TABLE Schedule (
    IdSchedule INT PRIMARY KEY IDENTITY(1,1),
    IdDoctor INT NOT NULL FOREIGN KEY REFERENCES ClinicDoctor(IdDoctor),
    WorkDate DATE NOT NULL,
    StartTime TIME NOT NULL,
    EndTime TIME NOT NULL,
    IsAvailable BIT DEFAULT 1
);

CREATE TABLE AppointmentClinic (
    IdAppointment INT PRIMARY KEY IDENTITY(1,1),
    IdPatient INT NOT NULL FOREIGN KEY REFERENCES ClinicPatient(IdPatient),
    IdSchedule INT NOT NULL FOREIGN KEY REFERENCES Schedule(IdSchedule),
    AppointmentDateTime DATETIME NOT NULL,
    Complaints NVARCHAR(500)
);

CREATE TABLE MedicalRecord (
    IdRecord INT PRIMARY KEY IDENTITY(1,1),
    IdPatient INT NOT NULL FOREIGN KEY REFERENCES ClinicPatient(IdPatient),
    RecordDate DATE NOT NULL DEFAULT GETDATE(),
    Diagnosis NVARCHAR(200),
    Treatment NVARCHAR(500),
    Allergies NVARCHAR(200)
);

INSERT INTO ClinicPatient (LastName, FirstName, BirthDate, Phone, Snils) VALUES
('Смирнов', 'Андрей', '1980-05-10', '+79161235000', '123-456-789 01'),
('Козлова', 'Елена', '1992-08-22', '+79161235001', '123-456-789 02');

INSERT INTO ClinicDoctor (LastName, FirstName, Specialization, Phone) VALUES
('Волкова', 'Татьяна', 'Терапевт', '+79161235002'),
('Новиков', 'Игорь', 'Хирург', '+79161235003');

INSERT INTO Schedule (IdDoctor, WorkDate, StartTime, EndTime, IsAvailable) VALUES
(1, '2025-04-20', '09:00', '13:00', 1),
(1, '2025-04-20', '14:00', '17:00', 1),
(2, '2025-04-21', '10:00', '14:00', 1);

INSERT INTO AppointmentClinic (IdPatient, IdSchedule, AppointmentDateTime, Complaints) VALUES
(1, 1, '2025-04-20 09:30:00', 'Кашель, температура'),
(2, 2, '2025-04-20 15:00:00', 'Боль в горле');

INSERT INTO MedicalRecord (IdPatient, RecordDate, Diagnosis, Treatment, Allergies) VALUES
(1, '2025-03-15', 'ОРВИ', 'Покой, обильное питьё', 'Пенициллин'),
(2, '2025-04-01', 'Ангина', 'Антибиотики', NULL);

-- Подзапрос: получение данных о конкретном пациенте (история болезни, аллергии, результаты)
DECLARE @PatientId INT = 1;
SELECT p.LastName, p.FirstName, p.BirthDate, p.Phone,
       (SELECT TOP 1 Diagnosis FROM MedicalRecord WHERE IdPatient = p.IdPatient ORDER BY RecordDate DESC) AS LastDiagnosis,
       (SELECT STRING_AGG(Allergies, ', ') FROM MedicalRecord WHERE IdPatient = p.IdPatient AND Allergies IS NOT NULL) AS Allergies
FROM ClinicPatient p
WHERE p.IdPatient = @PatientId;

-- Триггер для AppointmentClinic (история записи на приём)
CREATE TABLE AppointmentHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    AppointmentId INT,
    IdPatient INT,
    IdSchedule INT,
    AppointmentDateTime DATETIME,
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_AppointmentClinic_Audit
ON AppointmentClinic
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO AppointmentHistory (AppointmentId, IdPatient, IdSchedule, AppointmentDateTime, ChangeType)
    SELECT i.IdAppointment, i.IdPatient, i.IdSchedule, i.AppointmentDateTime, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdAppointment = i.IdAppointment);
    
    INSERT INTO AppointmentHistory (AppointmentId, IdPatient, IdSchedule, AppointmentDateTime, ChangeType)
    SELECT d.IdAppointment, d.IdPatient, d.IdSchedule, d.AppointmentDateTime, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdAppointment = d.IdAppointment);
    
    INSERT INTO AppointmentHistory (AppointmentId, IdPatient, IdSchedule, AppointmentDateTime, ChangeType)
    SELECT d.IdAppointment, d.IdPatient, d.IdSchedule, d.AppointmentDateTime, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdAppointment = i.IdAppointment;
    
    INSERT INTO AppointmentHistory (AppointmentId, IdPatient, IdSchedule, AppointmentDateTime, ChangeType)
    SELECT i.IdAppointment, i.IdPatient, i.IdSchedule, i.AppointmentDateTime, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdAppointment = d.IdAppointment;
END;
GO

-- Процедура: регистрация пациента на приём к врачу
CREATE PROCEDURE RegisterAppointment
    @IdPatient INT,
    @IdDoctor INT,
    @AppointmentDate DATE,
    @AppointmentTime TIME,
    @Complaints NVARCHAR(500)
AS
BEGIN
    DECLARE @ScheduleId INT;
    SELECT TOP 1 @ScheduleId = IdSchedule
    FROM Schedule
    WHERE IdDoctor = @IdDoctor
      AND WorkDate = @AppointmentDate
      AND StartTime <= @AppointmentTime
      AND EndTime >= @AppointmentTime
      AND IsAvailable = 1;
    
    IF @ScheduleId IS NULL
        THROW 50000, 'Время приёма недоступно', 1;
    
    INSERT INTO AppointmentClinic (IdPatient, IdSchedule, AppointmentDateTime, Complaints)
    VALUES (@IdPatient, @ScheduleId, CAST(@AppointmentDate AS DATETIME) + CAST(@AppointmentTime AS DATETIME), @Complaints);
    
    -- Помечаем слот как занятый (если нужно)
    UPDATE Schedule SET IsAvailable = 0 WHERE IdSchedule = @ScheduleId;
END;
GO

-- Пример вызова:
EXEC RegisterAppointment @IdPatient = 1, @IdDoctor = 1, @AppointmentDate = '2025-04-20', @AppointmentTime = '10:00', @Complaints = 'Головная боль';