-- Билет 22: Логистика транспорта (транспорт, маршруты, перевозки, топливо)

CREATE TABLE Transport (
    IdTransport INT PRIMARY KEY IDENTITY(1,1),
    PlateNumber NVARCHAR(20) UNIQUE NOT NULL,
    Model NVARCHAR(100) NOT NULL,
    FuelConsumption DECIMAL(6,2) NOT NULL,  -- л/100 км
    Status NVARCHAR(20) DEFAULT 'Доступен'  -- Доступен, В пути, На ремонте
);

CREATE TABLE Route (
    IdRoute INT PRIMARY KEY IDENTITY(1,1),
    StartPoint NVARCHAR(100) NOT NULL,
    EndPoint NVARCHAR(100) NOT NULL,
    DistanceKm DECIMAL(10,2) NOT NULL,
    EstimatedTimeMin INT NOT NULL
);

CREATE TABLE Shipment (
    IdShipment INT PRIMARY KEY IDENTITY(1,1),
    IdTransport INT NOT NULL FOREIGN KEY REFERENCES Transport(IdTransport),
    IdRoute INT NOT NULL FOREIGN KEY REFERENCES Route(IdRoute),
    DepartureDateTime DATETIME NOT NULL,
    ArrivalDateTime DATETIME,
    CargoDescription NVARCHAR(200)
);

INSERT INTO Transport (PlateNumber, Model, FuelConsumption, Status) VALUES
('А001ВС', 'Газель NEXT', 12.5, 'Доступен'),
('В456МК', 'Mercedes Sprinter', 15.0, 'В пути'),
('С789ОР', 'Ford Transit', 14.2, 'На ремонте');

INSERT INTO Route (StartPoint, EndPoint, DistanceKm, EstimatedTimeMin) VALUES
('Москва', 'Санкт-Петербург', 705, 540),
('Москва', 'Казань', 820, 600),
('Санкт-Петербург', 'Москва', 705, 540);

INSERT INTO Shipment (IdTransport, IdRoute, DepartureDateTime, ArrivalDateTime, CargoDescription) VALUES
(1, 1, '2025-04-10 08:00:00', '2025-04-10 17:30:00', 'Стройматериалы'),
(2, 2, '2025-04-12 06:00:00', NULL, 'Мебель');

-- Подзапрос: рассчитать расстояние и время в пути (для конкретного маршрута)
DECLARE @RouteId INT = 1;
SELECT DistanceKm, EstimatedTimeMin,
       CAST(DistanceKm / (SELECT AVG(FuelConsumption) FROM Transport) AS DECIMAL(10,2)) AS ApproxFuelLiters
FROM Route
WHERE IdRoute = @RouteId;

-- Триггер для Transport (история изменения статуса)
CREATE TABLE TransportStatusHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    TransportId INT,
    OldStatus NVARCHAR(20),
    NewStatus NVARCHAR(20),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Transport_Status
ON Transport
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO TransportStatusHistory (TransportId, OldStatus, NewStatus)
    SELECT d.IdTransport, d.Status, i.Status
    FROM deleted d
    INNER JOIN inserted i ON d.IdTransport = i.IdTransport
    WHERE d.Status != i.Status;
END;
GO

-- Процедура: вывести список транспорта по указанному статусу
CREATE PROCEDURE GetTransportByStatus
    @Status NVARCHAR(20)
AS
BEGIN
    SELECT IdTransport, PlateNumber, Model, FuelConsumption, Status
    FROM Transport
    WHERE Status = @Status;
END;
GO

EXEC GetTransportByStatus @Status = 'Доступен';