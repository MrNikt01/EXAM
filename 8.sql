-- Билет 8: Сеть отелей (гости, номера, бронирования, услуги)

CREATE TABLE Guest (
    IdGuest INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    Email NVARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE Room (
    IdRoom INT PRIMARY KEY IDENTITY(1,1),
    RoomNumber NVARCHAR(10) UNIQUE NOT NULL,
    RoomType NVARCHAR(50) NOT NULL,  -- 'Люкс', 'Стандарт' и т.д.
    PricePerNight DECIMAL(10,2) NOT NULL
);

CREATE TABLE Booking (
    IdBooking INT PRIMARY KEY IDENTITY(1,1),
    IdGuest INT NOT NULL FOREIGN KEY REFERENCES Guest(IdGuest),
    IdRoom INT NOT NULL FOREIGN KEY REFERENCES Room(IdRoom),
    CheckInDate DATE NOT NULL,
    CheckOutDate DATE NOT NULL,
    BookingDate DATE NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Service (
    IdService INT PRIMARY KEY IDENTITY(1,1),
    ServiceName NVARCHAR(100) UNIQUE NOT NULL,
    Price DECIMAL(10,2) NOT NULL
);

CREATE TABLE GuestService (
    IdGuestService INT PRIMARY KEY IDENTITY(1,1),
    IdBooking INT NOT NULL FOREIGN KEY REFERENCES Booking(IdBooking),
    IdService INT NOT NULL FOREIGN KEY REFERENCES Service(IdService),
    Quantity INT NOT NULL CHECK (Quantity > 0)
);

-- Тестовые данные
INSERT INTO Guest (LastName, FirstName, Phone, Email) VALUES
('Иванов', 'Иван', '+79161234700', 'ivanov@hotel.ru'),
('Петрова', 'Ольга', '+79161234701', 'petrova@hotel.ru'),
('Сидоров', 'Алексей', '+79161234702', 'sidorov@hotel.ru');

INSERT INTO Room (RoomNumber, RoomType, PricePerNight) VALUES
('101', 'Стандарт', 3000),
('102', 'Люкс', 8000),
('201', 'Люкс', 8500);

INSERT INTO Booking (IdGuest, IdRoom, CheckInDate, CheckOutDate, BookingDate) VALUES
(1, 2, '2025-04-10', '2025-04-15', DATEADD(DAY, -20, GETDATE())),
(2, 1, '2025-04-12', '2025-04-14', DATEADD(DAY, -15, GETDATE())),
(3, 3, '2025-04-20', '2025-04-25', DATEADD(DAY, -5, GETDATE()));

INSERT INTO Service (ServiceName, Price) VALUES
('Завтрак', 500),
('Спа', 2000),
('Трансфер', 1500);

INSERT INTO GuestService (IdBooking, IdService, Quantity) VALUES
(1, 1, 2),
(1, 2, 1),
(2, 1, 1);

-- Подзапрос: гости, забронировавшие номера типа «Люкс» за последние два месяца
SELECT g.LastName + ' ' + g.FirstName AS GuestName
FROM Guest g
WHERE g.IdGuest IN (
    SELECT b.IdGuest
    FROM Booking b
    JOIN Room r ON b.IdRoom = r.IdRoom
    WHERE r.RoomType = 'Люкс'
      AND b.BookingDate >= DATEADD(MONTH, -2, GETDATE())
);

-- Триггер для Booking (история)
CREATE TABLE BookingHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    BookingId INT,
    IdGuest INT,
    IdRoom INT,
    CheckInDate DATE,
    CheckOutDate DATE,
    BookingDate DATE,
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Booking_Audit
ON Booking
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO BookingHistory (BookingId, IdGuest, IdRoom, CheckInDate, CheckOutDate, BookingDate, ChangeType)
    SELECT i.IdBooking, i.IdGuest, i.IdRoom, i.CheckInDate, i.CheckOutDate, i.BookingDate, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdBooking = i.IdBooking);
    
    INSERT INTO BookingHistory (BookingId, IdGuest, IdRoom, CheckInDate, CheckOutDate, BookingDate, ChangeType)
    SELECT d.IdBooking, d.IdGuest, d.IdRoom, d.CheckInDate, d.CheckOutDate, d.BookingDate, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdBooking = d.IdBooking);
    
    INSERT INTO BookingHistory (BookingId, IdGuest, IdRoom, CheckInDate, CheckOutDate, BookingDate, ChangeType)
    SELECT d.IdBooking, d.IdGuest, d.IdRoom, d.CheckInDate, d.CheckOutDate, d.BookingDate, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdBooking = i.IdBooking;
    
    INSERT INTO BookingHistory (BookingId, IdGuest, IdRoom, CheckInDate, CheckOutDate, BookingDate, ChangeType)
    SELECT i.IdBooking, i.IdGuest, i.IdRoom, i.CheckInDate, i.CheckOutDate, i.BookingDate, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdBooking = d.IdBooking;
END;
GO

-- Процедура: список заказанных услуг для гостя (по всем его бронированиям)
CREATE PROCEDURE GetGuestServices
    @IdGuest INT
AS
BEGIN
    SELECT s.ServiceName, gs.Quantity, (s.Price * gs.Quantity) AS TotalPrice
    FROM GuestService gs
    JOIN Booking b ON gs.IdBooking = b.IdBooking
    JOIN Service s ON gs.IdService = s.IdService
    WHERE b.IdGuest = @IdGuest;
END;
GO

EXEC GetGuestServices @IdGuest = 1;