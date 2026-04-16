-- Билет 11: Авиакомпания (рейсы, самолёты, пассажиры, бронирования)

CREATE TABLE Airplane (
    IdAirplane INT PRIMARY KEY IDENTITY(1,1),
    Model NVARCHAR(100) NOT NULL,
    Capacity INT NOT NULL CHECK (Capacity > 0)
);

CREATE TABLE Flight (
    IdFlight INT PRIMARY KEY IDENTITY(1,1),
    FlightNumber NVARCHAR(10) UNIQUE NOT NULL,
    IdAirplane INT NOT NULL FOREIGN KEY REFERENCES Airplane(IdAirplane),
    DepartureCity NVARCHAR(100) NOT NULL,
    ArrivalCity NVARCHAR(100) NOT NULL,
    DepartureTime DATETIME NOT NULL
);

CREATE TABLE Passenger (
    IdPassenger INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    PassportNumber NVARCHAR(20) UNIQUE NOT NULL
);

CREATE TABLE FlightBooking (
    IdBooking INT PRIMARY KEY IDENTITY(1,1),
    IdFlight INT NOT NULL FOREIGN KEY REFERENCES Flight(IdFlight),
    IdPassenger INT NOT NULL FOREIGN KEY REFERENCES Passenger(IdPassenger),
    BookingDate DATETIME DEFAULT GETDATE()
);

INSERT INTO Airplane (Model, Capacity) VALUES
('Boeing 737', 180),
('Airbus A320', 200),
('Boeing 777', 350);

INSERT INTO Flight (FlightNumber, IdAirplane, DepartureCity, ArrivalCity, DepartureTime) VALUES
('SU100', 1, 'Москва', 'Сочи', '2025-05-01 08:00:00'),
('SU200', 2, 'Москва', 'Санкт-Петербург', '2025-05-01 10:00:00'),
('SU300', 1, 'Сочи', 'Москва', '2025-05-02 18:00:00');

INSERT INTO Passenger (LastName, FirstName, PassportNumber) VALUES
('Иванов', 'Иван', '4510 123456'),
('Петрова', 'Мария', '4510 654321'),
('Сидоров', 'Алексей', '4510 789012');

INSERT INTO FlightBooking (IdFlight, IdPassenger, BookingDate) VALUES
(1, 1, DATEADD(DAY, -5, GETDATE())),
(1, 2, DATEADD(DAY, -3, GETDATE())),
(2, 3, DATEADD(DAY, -4, GETDATE()));

-- Подзапрос: рейсы, на которые забронировано более 80% мест
-- Сначала вычисляем количество бронирований на рейс, затем сравниваем с вместимостью
SELECT f.FlightNumber,
       (SELECT COUNT(*) FROM FlightBooking fb WHERE fb.IdFlight = f.IdFlight) AS BookedCount,
       a.Capacity
FROM Flight f
JOIN Airplane a ON f.IdAirplane = a.IdAirplane
WHERE (SELECT COUNT(*) FROM FlightBooking fb WHERE fb.IdFlight = f.IdFlight) > 0.8 * a.Capacity;

-- Триггер для FlightBooking
CREATE TABLE FlightBookingHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    BookingId INT,
    IdFlight INT,
    IdPassenger INT,
    BookingDate DATETIME,
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_FlightBooking_Audit
ON FlightBooking
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO FlightBookingHistory (BookingId, IdFlight, IdPassenger, BookingDate, ChangeType)
    SELECT i.IdBooking, i.IdFlight, i.IdPassenger, i.BookingDate, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdBooking = i.IdBooking);
    
    INSERT INTO FlightBookingHistory (BookingId, IdFlight, IdPassenger, BookingDate, ChangeType)
    SELECT d.IdBooking, d.IdFlight, d.IdPassenger, d.BookingDate, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdBooking = d.IdBooking);
    
    INSERT INTO FlightBookingHistory (BookingId, IdFlight, IdPassenger, BookingDate, ChangeType)
    SELECT d.IdBooking, d.IdFlight, d.IdPassenger, d.BookingDate, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdBooking = i.IdBooking;
    
    INSERT INTO FlightBookingHistory (BookingId, IdFlight, IdPassenger, BookingDate, ChangeType)
    SELECT i.IdBooking, i.IdFlight, i.IdPassenger, i.BookingDate, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdBooking = d.IdBooking;
END;
GO

-- Процедура: все будущие рейсы пассажира
CREATE PROCEDURE GetPassengerFutureFlights
    @IdPassenger INT
AS
BEGIN
    SELECT f.FlightNumber, f.DepartureCity, f.ArrivalCity, f.DepartureTime
    FROM FlightBooking fb
    JOIN Flight f ON fb.IdFlight = f.IdFlight
    WHERE fb.IdPassenger = @IdPassenger
      AND f.DepartureTime > GETDATE()
    ORDER BY f.DepartureTime;
END;
GO

EXEC GetPassengerFutureFlights @IdPassenger = 1;