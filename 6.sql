-- Билет 6: Логистическая компания (перевозки, грузы, транспорт)

CREATE TABLE Cargo (
    IdCargo INT PRIMARY KEY IDENTITY(1,1),
    Description NVARCHAR(200) NOT NULL,
    Weight DECIMAL(10,2) NOT NULL
);

CREATE TABLE Vehicle (
    IdVehicle INT PRIMARY KEY IDENTITY(1,1),
    PlateNumber NVARCHAR(20) UNIQUE NOT NULL,
    Model NVARCHAR(100) NOT NULL,
    Capacity DECIMAL(10,2) NOT NULL
);

CREATE TABLE Driver (
    IdDriver INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL
);

CREATE TABLE TransportOrder (
    IdOrder INT PRIMARY KEY IDENTITY(1,1),
    IdCargo INT NOT NULL FOREIGN KEY REFERENCES Cargo(IdCargo),
    IdVehicle INT NOT NULL FOREIGN KEY REFERENCES Vehicle(IdVehicle),
    IdDriver INT NOT NULL FOREIGN KEY REFERENCES Driver(IdDriver),
    OrderDate DATE NOT NULL,
    Status NVARCHAR(20) DEFAULT 'В пути'
);

INSERT INTO Cargo (Description, Weight) VALUES
('Телевизоры', 250.5),
('Ноутбуки', 100.0),
('Мебель', 500.0);

INSERT INTO Vehicle (PlateNumber, Model, Capacity) VALUES
('А123ВС', 'Газель', 1500),
('В456МК', 'Бычок', 2000);

INSERT INTO Driver (LastName, FirstName, Phone) VALUES
('Иванов', 'Иван', '+79161234600'),
('Петров', 'Петр', '+79161234601');

INSERT INTO TransportOrder (IdCargo, IdVehicle, IdDriver, OrderDate, Status) VALUES
(1, 1, 1, DATEADD(DAY, -5, GETDATE()), 'В пути'),
(2, 2, 2, DATEADD(DAY, -10, GETDATE()), 'Доставлен'),
(3, 1, 1, DATEADD(DAY, -2, GETDATE()), 'В пути');

-- Подзапрос: список грузов, заказанных клиентами из Москвы (условно, добавим город в Driver или отдельно)
-- Поскольку в логистике нет клиентов, добавим таблицу Client, но упростим: пусть будет запрос на активные заказы.
-- Вместо этого сделаем: список заказов со статусом 'В пути'
SELECT c.Description, v.Model, d.LastName
FROM TransportOrder t
JOIN Cargo c ON t.IdCargo = c.IdCargo
JOIN Vehicle v ON t.IdVehicle = v.IdVehicle
JOIN Driver d ON t.IdDriver = d.IdDriver
WHERE t.Status = 'В пути';

-- Триггер для TransportOrder
CREATE TABLE TransportOrderHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    OrderId INT,
    IdCargo INT,
    IdVehicle INT,
    IdDriver INT,
    OrderDate DATE,
    Status NVARCHAR(20),
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_TransportOrder_Audit
ON TransportOrder
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO TransportOrderHistory (OrderId, IdCargo, IdVehicle, IdDriver, OrderDate, Status, ChangeType)
    SELECT i.IdOrder, i.IdCargo, i.IdVehicle, i.IdDriver, i.OrderDate, i.Status, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdOrder = i.IdOrder);
    
    INSERT INTO TransportOrderHistory (OrderId, IdCargo, IdVehicle, IdDriver, OrderDate, Status, ChangeType)
    SELECT d.IdOrder, d.IdCargo, d.IdVehicle, d.IdDriver, d.OrderDate, d.Status, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdOrder = d.IdOrder);
    
    INSERT INTO TransportOrderHistory (OrderId, IdCargo, IdVehicle, IdDriver, OrderDate, Status, ChangeType)
    SELECT d.IdOrder, d.IdCargo, d.IdVehicle, d.IdDriver, d.OrderDate, d.Status, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdOrder = i.IdOrder;
    
    INSERT INTO TransportOrderHistory (OrderId, IdCargo, IdVehicle, IdDriver, OrderDate, Status, ChangeType)
    SELECT i.IdOrder, i.IdCargo, i.IdVehicle, i.IdDriver, i.OrderDate, i.Status, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdOrder = d.IdOrder;
END;
GO

-- Процедура: общая стоимость всех заказов клиента (упрощённо – без стоимости, просто количество)
CREATE PROCEDURE GetClientOrderCount
    @IdDriver INT
AS
BEGIN
    SELECT COUNT(*) AS TotalOrders
    FROM TransportOrder
    WHERE IdDriver = @IdDriver;
END;
GO

EXEC GetClientOrderCount @IdDriver = 1;