-- Билет 20: Служба доставки еды (заказы, клиенты, рестораны, блюда, курьеры, статусы)

CREATE TABLE DeliveryClient (
    IdClient INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    Address NVARCHAR(200) NOT NULL
);

CREATE TABLE DeliveryRestaurant (
    IdRestaurant INT PRIMARY KEY IDENTITY(1,1),
    Name NVARCHAR(100) NOT NULL,
    Address NVARCHAR(200) NOT NULL
);

CREATE TABLE DeliveryDish (
    IdDish INT PRIMARY KEY IDENTITY(1,1),
    NameDish NVARCHAR(100) NOT NULL,
    Price DECIMAL(10,2) NOT NULL,
    IdRestaurant INT NOT NULL FOREIGN KEY REFERENCES DeliveryRestaurant(IdRestaurant)
);

CREATE TABLE DeliveryOrder (
    IdOrder INT PRIMARY KEY IDENTITY(1,1),
    IdClient INT NOT NULL FOREIGN KEY REFERENCES DeliveryClient(IdClient),
    OrderDateTime DATETIME NOT NULL DEFAULT GETDATE(),
    Status NVARCHAR(20) NOT NULL DEFAULT 'Новый',  -- Новый, Готовится, В пути, Доставлен, Отменён
    TotalAmount DECIMAL(10,2)
);

CREATE TABLE OrderItemDelivery (
    IdOrderItem INT PRIMARY KEY IDENTITY(1,1),
    IdOrder INT NOT NULL FOREIGN KEY REFERENCES DeliveryOrder(IdOrder),
    IdDish INT NOT NULL FOREIGN KEY REFERENCES DeliveryDish(IdDish),
    Quantity INT NOT NULL CHECK (Quantity > 0)
);

INSERT INTO DeliveryClient (LastName, FirstName, Phone, Address) VALUES
('Иванов', 'Иван', '+79161235200', 'Москва, ул. Тверская, 10, кв.5'),
('Петрова', 'Ольга', '+79161235201', 'Москва, Ленинский пр-т, 25, кв.12');

INSERT INTO DeliveryRestaurant (Name, Address) VALUES
('Суши Wok', 'Москва, ул. Пушкина, 5'),
('Пицца-Хаус', 'Москва, ул. Лермонтова, 15');

INSERT INTO DeliveryDish (NameDish, Price, IdRestaurant) VALUES
('Филадельфия ролл', 550, 1),
('Пицца Маргарита', 450, 2),
('Суши сет', 1200, 1);

INSERT INTO DeliveryOrder (IdClient, OrderDateTime, Status, TotalAmount) VALUES
(1, DATEADD(HOUR, -3, GETDATE()), 'Доставлен', 1000),
(2, DATEADD(HOUR, -1, GETDATE()), 'В пути', 450),
(1, GETDATE(), 'Новый', NULL);

INSERT INTO OrderItemDelivery (IdOrder, IdDish, Quantity) VALUES
(1, 1, 1), (1, 3, 1), (2, 2, 1), (3, 1, 2);

-- Подзапрос: получить список заказов с выборкой всех активных (статус не 'Доставлен' и не 'Отменён')
SELECT o.IdOrder, o.OrderDateTime, o.Status, c.LastName, c.FirstName
FROM DeliveryOrder o
JOIN DeliveryClient c ON o.IdClient = c.IdClient
WHERE o.Status NOT IN ('Доставлен', 'Отменён');

-- Триггер для DeliveryOrder (история изменения статуса)
CREATE TABLE OrderStatusHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    OrderId INT,
    OldStatus NVARCHAR(20),
    NewStatus NVARCHAR(20),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_OrderStatus_Audit
ON DeliveryOrder
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO OrderStatusHistory (OrderId, OldStatus, NewStatus)
    SELECT d.IdOrder, d.Status, i.Status
    FROM deleted d
    INNER JOIN inserted i ON d.IdOrder = i.IdOrder
    WHERE d.Status != i.Status;
END;
GO

-- Процедура: изменение статуса заказа
CREATE PROCEDURE UpdateOrderStatus
    @IdOrder INT,
    @NewStatus NVARCHAR(20)
AS
BEGIN
    UPDATE DeliveryOrder
    SET Status = @NewStatus
    WHERE IdOrder = @IdOrder;
END;
GO

EXEC UpdateOrderStatus @IdOrder = 3, @NewStatus = 'Готовится';