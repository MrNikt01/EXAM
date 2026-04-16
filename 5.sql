-- Билет 5: Интернет-магазин (клиенты, заказы, товары)

CREATE TABLE Customer (
    IdCustomer INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Email NVARCHAR(50) UNIQUE NOT NULL,
    City NVARCHAR(100) NOT NULL
);

CREATE TABLE ProductOnline (
    IdProduct INT PRIMARY KEY IDENTITY(1,1),
    NameProduct NVARCHAR(100) UNIQUE NOT NULL,
    Price DECIMAL(10,2) NOT NULL
);

CREATE TABLE OrderOnline (
    IdOrder INT PRIMARY KEY IDENTITY(1,1),
    IdCustomer INT NOT NULL FOREIGN KEY REFERENCES Customer(IdCustomer),
    OrderDate DATE NOT NULL
);

CREATE TABLE OrderItem (
    IdOrderItem INT PRIMARY KEY IDENTITY(1,1),
    IdOrder INT NOT NULL FOREIGN KEY REFERENCES OrderOnline(IdOrder),
    IdProduct INT NOT NULL FOREIGN KEY REFERENCES ProductOnline(IdProduct),
    Quantity INT NOT NULL CHECK (Quantity > 0)
);

INSERT INTO Customer (LastName, FirstName, Email, City) VALUES
('Иванов', 'Иван', 'ivan@mail.ru', 'Москва'),
('Петров', 'Петр', 'petr@mail.ru', 'Москва'),
('Сидорова', 'Анна', 'anna@mail.ru', 'Санкт-Петербург');

INSERT INTO ProductOnline (NameProduct, Price) VALUES
('Ноутбук', 50000),
('Мышь', 1500),
('Клавиатура', 3000);

INSERT INTO OrderOnline (IdCustomer, OrderDate) VALUES
(1, DATEADD(DAY, -3, GETDATE())),
(1, DATEADD(DAY, -10, GETDATE())),
(2, DATEADD(DAY, -5, GETDATE()));

INSERT INTO OrderItem (IdOrder, IdProduct, Quantity) VALUES
(1, 1, 1),
(1, 2, 2),
(2, 3, 1),
(3, 1, 1),
(3, 2, 1);

-- Подзапрос: товары, заказанные клиентами из Москвы за последнюю неделю
SELECT DISTINCT p.NameProduct
FROM ProductOnline p
WHERE p.IdProduct IN (
    SELECT oi.IdProduct
    FROM OrderItem oi
    JOIN OrderOnline o ON oi.IdOrder = o.IdOrder
    JOIN Customer c ON o.IdCustomer = c.IdCustomer
    WHERE c.City = 'Москва'
      AND o.OrderDate >= DATEADD(DAY, -7, GETDATE())
);

-- Триггер для OrderItem (история)
CREATE TABLE OrderItemHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    OrderItemId INT,
    IdOrder INT,
    IdProduct INT,
    Quantity INT,
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_OrderItem_Audit
ON OrderItem
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO OrderItemHistory (OrderItemId, IdOrder, IdProduct, Quantity, ChangeType)
    SELECT i.IdOrderItem, i.IdOrder, i.IdProduct, i.Quantity, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdOrderItem = i.IdOrderItem);
    
    INSERT INTO OrderItemHistory (OrderItemId, IdOrder, IdProduct, Quantity, ChangeType)
    SELECT d.IdOrderItem, d.IdOrder, d.IdProduct, d.Quantity, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdOrderItem = d.IdOrderItem);
    
    INSERT INTO OrderItemHistory (OrderItemId, IdOrder, IdProduct, Quantity, ChangeType)
    SELECT d.IdOrderItem, d.IdOrder, d.IdProduct, d.Quantity, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdOrderItem = i.IdOrderItem;
    
    INSERT INTO OrderItemHistory (OrderItemId, IdOrder, IdProduct, Quantity, ChangeType)
    SELECT i.IdOrderItem, i.IdOrder, i.IdProduct, i.Quantity, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdOrderItem = d.IdOrderItem;
END;
GO

-- Процедура: общая стоимость заказов клиента
CREATE PROCEDURE GetCustomerTotalCost
    @IdCustomer INT
AS
BEGIN
    SELECT SUM(oi.Quantity * p.Price) AS TotalCost
    FROM OrderOnline o
    JOIN OrderItem oi ON o.IdOrder = oi.IdOrder
    JOIN ProductOnline p ON oi.IdProduct = p.IdProduct
    WHERE o.IdCustomer = @IdCustomer;
END;
GO

EXEC GetCustomerTotalCost @IdCustomer = 1;