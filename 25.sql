-- Билет 25: Отель (гости, номера, бронирования, услуги)

CREATE TABLE HotelGuest (
    IdGuest INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    Email NVARCHAR(50) UNIQUE
);

CREATE TABLE HotelRoom (
    IdRoom INT PRIMARY KEY IDENTITY(1,1),
    RoomNumber NVARCHAR(10) UNIQUE NOT NULL,
    RoomType NVARCHAR(50) NOT NULL, -- 'Стандарт', 'Люкс', 'Полулюкс'
    PricePerNight DECIMAL(10,2) NOT NULL,
    IsAvailable BIT DEFAULT 1
);

CREATE TABLE HotelBooking (
    IdBooking INT PRIMARY KEY IDENTITY(1,1),
    IdGuest INT NOT NULL FOREIGN KEY REFERENCES HotelGuest(IdGuest),
    IdRoom INT NOT NULL FOREIGN KEY REFERENCES HotelRoom(IdRoom),
    CheckInDate DATE NOT NULL,
    CheckOutDate DATE NOT NULL,
    BookingDate DATE NOT NULL DEFAULT GETDATE(),
    TotalAmount DECIMAL(12,2)
);

CREATE TABLE HotelService (
    IdService INT PRIMARY KEY IDENTITY(1,1),
    ServiceName NVARCHAR(100) UNIQUE NOT NULL,
    Price DECIMAL(10,2) NOT NULL
);

CREATE TABLE BookingService (
    IdBookingService INT PRIMARY KEY IDENTITY(1,1),
    IdBooking INT NOT NULL FOREIGN KEY REFERENCES HotelBooking(IdBooking),
    IdService INT NOT NULL FOREIGN KEY REFERENCES HotelService(IdService),
    Quantity INT NOT NULL
);

-- Данные
INSERT INTO HotelGuest (LastName, FirstName, Phone, Email) VALUES
('Иванов', 'Иван', '+79161235400', 'ivan@hotel.com'),
('Петрова', 'Мария', '+79161235401', 'maria@hotel.com');

INSERT INTO HotelRoom (RoomNumber, RoomType, PricePerNight, IsAvailable) VALUES
('101', 'Стандарт', 3000, 1),
('102', 'Люкс', 8000, 1),
('103', 'Стандарт', 3000, 0);

INSERT INTO HotelBooking (IdGuest, IdRoom, CheckInDate, CheckOutDate, BookingDate, TotalAmount) VALUES
(1, 2, '2025-05-01', '2025-05-05', DATEADD(DAY, -10, GETDATE()), 32000),
(2, 1, '2025-04-20', '2025-04-22', DATEADD(DAY, -15, GETDATE()), 6000);

INSERT INTO HotelService (ServiceName, Price) VALUES
('Завтрак', 500),
('Спа', 2500),
('Трансфер', 1500);

INSERT INTO BookingService (IdBooking, IdService, Quantity) VALUES
(1, 1, 2), (1, 2, 1);

-- Подзапрос: получить список доступных номеров на определённую дату
DECLARE @CheckDate DATE = '2025-05-02';
SELECT r.RoomNumber, r.RoomType, r.PricePerNight
FROM HotelRoom r
WHERE r.IsAvailable = 1
  AND NOT EXISTS (
    SELECT 1 FROM HotelBooking b
    WHERE b.IdRoom = r.IdRoom
      AND @CheckDate BETWEEN b.CheckInDate AND DATEADD(DAY, -1, b.CheckOutDate)
  );

-- Триггер: при создании бронирования уменьшаем доступность номера и сохраняем историю
CREATE TABLE BookingAudit (
    AuditId INT IDENTITY PRIMARY KEY,
    BookingId INT,
    Action NVARCHAR(20),
    AuditDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_HotelBooking_Insert
ON HotelBooking
AFTER INSERT
AS
BEGIN
    UPDATE hr SET IsAvailable = 0
    FROM HotelRoom hr
    INNER JOIN inserted i ON hr.IdRoom = i.IdRoom;
    
    INSERT INTO BookingAudit (BookingId, Action)
    SELECT IdBooking, 'INSERT' FROM inserted;
END;
GO

-- Процедура: обновление стоимости номера
CREATE PROCEDURE UpdateRoomPrice
    @IdRoom INT,
    @NewPrice DECIMAL(10,2)
AS
BEGIN
    UPDATE HotelRoom
    SET PricePerNight = @NewPrice
    WHERE IdRoom = @IdRoom;
END;
GO

EXEC UpdateRoomPrice @IdRoom = 1, @NewPrice = 3500;