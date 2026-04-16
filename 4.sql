-- Билет 4: Больница (пациенты, врачи, назначения)

CREATE TABLE Patient (
    IdPatient INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    MiddleName NVARCHAR(75),
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    BirthDate DATE NOT NULL
);

CREATE TABLE Doctor (
    IdDoctor INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    MiddleName NVARCHAR(75),
    Specialization NVARCHAR(100) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL
);

CREATE TABLE Appointment (
    IdAppointment INT PRIMARY KEY IDENTITY(1,1),
    IdPatient INT NOT NULL FOREIGN KEY REFERENCES Patient(IdPatient),
    IdDoctor INT NOT NULL FOREIGN KEY REFERENCES Doctor(IdDoctor),
    AppointDate DATE NOT NULL,
    Diagnosis NVARCHAR(200)
);

INSERT INTO Patient (LastName, FirstName, MiddleName, Phone, BirthDate) VALUES
('Смирнов', 'Андрей', 'Петрович', '+79161234590', '1980-05-10'),
('Козлова', 'Елена', 'Ивановна', '+79161234591', '1992-08-22'),
('Морозов', 'Дмитрий', 'Сергеевич', '+79161234592', '1975-12-03');

INSERT INTO Doctor (LastName, FirstName, MiddleName, Specialization, Phone) VALUES
('Волкова', 'Татьяна', 'Николаевна', 'Терапевт', '+79161234593'),
('Новиков', 'Игорь', 'Александрович', 'Хирург', '+79161234594');

INSERT INTO Appointment (IdPatient, IdDoctor, AppointDate, Diagnosis) VALUES
(1, 1, DATEADD(DAY, -5, GETDATE()), 'ОРВИ'),
(1, 2, DATEADD(DAY, -20, GETDATE()), 'Перелом'),
(2, 1, DATEADD(DAY, -3, GETDATE()), 'Гипертония'),
(3, 1, DATEADD(DAY, -10, GETDATE()), 'Бронхит');

-- Подзапрос: пациенты с назначениями за последние 2 недели, сгруппированные по врачам
SELECT d.LastName + ' ' + d.FirstName AS Doctor,
       p.LastName + ' ' + p.FirstName AS Patient,
       a.AppointDate
FROM Appointment a
JOIN Doctor d ON a.IdDoctor = d.IdDoctor
JOIN Patient p ON a.IdPatient = p.IdPatient
WHERE a.AppointDate >= DATEADD(DAY, -14, GETDATE())
ORDER BY d.LastName;

-- Триггер для Appointment (история)
CREATE TABLE AppointmentHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    AppointmentId INT,
    IdPatient INT,
    IdDoctor INT,
    AppointDate DATE,
    Diagnosis NVARCHAR(200),
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Appointment_Audit
ON Appointment
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO AppointmentHistory (AppointmentId, IdPatient, IdDoctor, AppointDate, Diagnosis, ChangeType)
    SELECT i.IdAppointment, i.IdPatient, i.IdDoctor, i.AppointDate, i.Diagnosis, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdAppointment = i.IdAppointment);
    
    INSERT INTO AppointmentHistory (AppointmentId, IdPatient, IdDoctor, AppointDate, Diagnosis, ChangeType)
    SELECT d.IdAppointment, d.IdPatient, d.IdDoctor, d.AppointDate, d.Diagnosis, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdAppointment = d.IdAppointment);
    
    INSERT INTO AppointmentHistory (AppointmentId, IdPatient, IdDoctor, AppointDate, Diagnosis, ChangeType)
    SELECT d.IdAppointment, d.IdPatient, d.IdDoctor, d.AppointDate, d.Diagnosis, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdAppointment = i.IdAppointment;
    
    INSERT INTO AppointmentHistory (AppointmentId, IdPatient, IdDoctor, AppointDate, Diagnosis, ChangeType)
    SELECT i.IdAppointment, i.IdPatient, i.IdDoctor, i.AppointDate, i.Diagnosis, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdAppointment = d.IdAppointment;
END;
GO

-- Процедура: все медицинские записи пациента
CREATE PROCEDURE GetPatientRecords
    @IdPatient INT
AS
BEGIN
    SELECT a.AppointDate, d.LastName + ' ' + d.FirstName AS Doctor, a.Diagnosis
    FROM Appointment a
    JOIN Doctor d ON a.IdDoctor = d.IdDoctor
    WHERE a.IdPatient = @IdPatient
    ORDER BY a.AppointDate DESC;
END;
GO

EXEC GetPatientRecords @IdPatient = 1;