-- Билет 26: Аэропорт (рейсы, пассажиры, регистрация, багаж)

CREATE TABLE AirlineFlight (
    IdFlight INT PRIMARY KEY IDENTITY(1,1),
    FlightNumber NVARCHAR(10) UNIQUE NOT NULL,
    DepartureAirport NVARCHAR(100) NOT NULL,
    ArrivalAirport NVARCHAR(100) NOT NULL,
    DepartureDateTime DATETIME NOT NULL,
    ArrivalDateTime DATETIME NOT NULL,
    Status NVARCHAR(20) DEFAULT 'По расписанию'  -- По расписанию, Задержан, Вылетел, Прибыл
);

CREATE TABLE AirlinePassenger (
    IdPassenger INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    PassportNumber NVARCHAR(20) UNIQUE NOT NULL,
    Phone NVARCHAR(17)
);

CREATE TABLE CheckIn (
    IdCheckIn INT PRIMARY KEY IDENTITY(1,1),
    IdFlight INT NOT NULL FOREIGN KEY REFERENCES AirlineFlight(IdFlight),
    IdPassenger INT NOT NULL FOREIGN KEY REFERENCES AirlinePassenger(IdPassenger),
    CheckInTime DATETIME NOT NULL DEFAULT GETDATE(),
    SeatNumber NVARCHAR(10),
    BaggageWeight DECIMAL(8,2) DEFAULT 0
);

INSERT INTO AirlineFlight (FlightNumber, DepartureAirport, ArrivalAirport, DepartureDateTime, ArrivalDateTime, Status) VALUES
('SU100', 'SVO', 'LED', '2025-05-10 08:00:00', '2025-05-10 09:30:00', 'По расписанию'),
('SU200', 'DME', 'KZN', '2025-05-10 12:00:00', '2025-05-10 14:00:00', 'Задержан');

INSERT INTO AirlinePassenger (LastName, FirstName, PassportNumber, Phone) VALUES
('Иванов', 'Иван', '4510 123456', '+79161235500'),
('Петрова', 'Мария', '4510 654321', '+79161235501');

INSERT INTO CheckIn (IdFlight, IdPassenger, CheckInTime, SeatNumber, BaggageWeight) VALUES
(1, 1, DATEADD(HOUR, -2, GETDATE()), '12A', 20),
(1, 2, DATEADD(HOUR, -1, GETDATE()), '12B', 15);

-- Подзапрос: отслеживание текущего статуса рейса
DECLARE @FlightId INT = 1;
SELECT FlightNumber, DepartureAirport, ArrivalAirport, DepartureDateTime, Status
FROM AirlineFlight
WHERE IdFlight = @FlightId;

-- Триггер: при изменении статуса рейса логируем в историю
CREATE TABLE FlightStatusHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    FlightId INT,
    OldStatus NVARCHAR(20),
    NewStatus NVARCHAR(20),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_FlightStatus
ON AirlineFlight
AFTER UPDATE
AS
BEGIN
    INSERT INTO FlightStatusHistory (FlightId, OldStatus, NewStatus)
    SELECT d.IdFlight, d.Status, i.Status
    FROM deleted d
    INNER JOIN inserted i ON d.IdFlight = i.IdFlight
    WHERE d.Status != i.Status;
END;
GO

-- Процедура: регистрация пассажира
CREATE PROCEDURE RegisterPassenger
    @FlightNumber NVARCHAR(10),
    @PassportNumber NVARCHAR(20),
    @SeatNumber NVARCHAR(10),
    @BaggageWeight DECIMAL(8,2)
AS
BEGIN
    DECLARE @FlightId INT = (SELECT IdFlight FROM AirlineFlight WHERE FlightNumber = @FlightNumber);
    DECLARE @PassengerId INT = (SELECT IdPassenger FROM AirlinePassenger WHERE PassportNumber = @PassportNumber);
    
    IF @PassengerId IS NULL
        THROW 50000, 'Пассажир не найден', 1;
    IF @FlightId IS NULL
        THROW 50000, 'Рейс не найден', 1;
    
    INSERT INTO CheckIn (IdFlight, IdPassenger, SeatNumber, BaggageWeight)
    VALUES (@FlightId, @PassengerId, @SeatNumber, @BaggageWeight);
END;
GO

-- Пример: EXEC RegisterPassenger @FlightNumber='SU100', @PassportNumber='4510 123456', @SeatNumber='14C', @BaggageWeight=25;