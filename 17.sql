-- Билет 17: Управление складскими запасами (склады, товары, поставщики, заказы)

CREATE TABLE Warehouse (
    IdWarehouse INT PRIMARY KEY IDENTITY(1,1),
    Name NVARCHAR(100) NOT NULL,
    Address NVARCHAR(200) NOT NULL
);

CREATE TABLE SupplyProduct (
    IdProduct INT PRIMARY KEY IDENTITY(1,1),
    ProductName NVARCHAR(100) UNIQUE NOT NULL,
    UnitPrice DECIMAL(10,2) NOT NULL
);

CREATE TABLE Supplier (
    IdSupplier INT PRIMARY KEY IDENTITY(1,1),
    CompanyName NVARCHAR(100) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL
);

CREATE TABLE Stock (
    IdStock INT PRIMARY KEY IDENTITY(1,1),
    IdWarehouse INT NOT NULL FOREIGN KEY REFERENCES Warehouse(IdWarehouse),
    IdProduct INT NOT NULL FOREIGN KEY REFERENCES SupplyProduct(IdProduct),
    Quantity DECIMAL(12,2) NOT NULL CHECK (Quantity >= 0)
);

CREATE TABLE SupplyOrder (
    IdOrder INT PRIMARY KEY IDENTITY(1,1),
    IdSupplier INT NOT NULL FOREIGN KEY REFERENCES Supplier(IdSupplier),
    IdProduct INT NOT NULL FOREIGN KEY REFERENCES SupplyProduct(IdProduct),
    OrderDate DATE NOT NULL DEFAULT GETDATE(),
    QuantityOrdered DECIMAL(12,2) NOT NULL,
    Status NVARCHAR(20) DEFAULT 'Новый'
);

INSERT INTO Warehouse (Name, Address) VALUES
('Склад №1 (Северный)', 'Москва, ул. Северная, 1'),
('Склад №2 (Южный)', 'Москва, ул. Южная, 2');

INSERT INTO SupplyProduct (ProductName, UnitPrice) VALUES
('Молоко', 60),
('Хлеб', 35),
('Яйца', 90);

INSERT INTO Supplier (CompanyName, Phone) VALUES
('ООО "ПродуктСервис"', '+74951234567'),
('ИП Иванов', '+74957654321');

INSERT INTO Stock (IdWarehouse, IdProduct, Quantity) VALUES
(1, 1, 500), (1, 2, 200), (2, 1, 300), (2, 3, 100);

INSERT INTO SupplyOrder (IdSupplier, IdProduct, OrderDate, QuantityOrdered, Status) VALUES
(1, 1, DATEADD(DAY, -3, GETDATE()), 200, 'Доставлен'),
(2, 2, DATEADD(DAY, -1, GETDATE()), 100, 'В пути');

-- Подзапрос: получить количество товара на определённом складе
DECLARE @WarehouseId INT = 1, @ProductId INT = 1;
SELECT ISNULL(Quantity, 0) AS StockQuantity
FROM Stock
WHERE IdWarehouse = @WarehouseId AND IdProduct = @ProductId;

-- Триггер для Stock (история изменений остатков)
CREATE TABLE StockHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    StockId INT,
    IdWarehouse INT,
    IdProduct INT,
    OldQuantity DECIMAL(12,2),
    NewQuantity DECIMAL(12,2),
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Stock_Audit
ON Stock
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO StockHistory (StockId, IdWarehouse, IdProduct, OldQuantity, NewQuantity, ChangeType)
    SELECT d.IdStock, d.IdWarehouse, d.IdProduct, d.Quantity, i.Quantity, 'UPDATE'
    FROM deleted d
    INNER JOIN inserted i ON d.IdStock = i.IdStock
    WHERE d.Quantity != i.Quantity;
END;
GO

-- Процедура: создание нового заказа у выбранного поставщика
CREATE PROCEDURE CreateSupplyOrder
    @IdSupplier INT,
    @IdProduct INT,
    @Quantity DECIMAL(12,2)
AS
BEGIN
    INSERT INTO SupplyOrder (IdSupplier, IdProduct, OrderDate, QuantityOrdered, Status)
    VALUES (@IdSupplier, @IdProduct, GETDATE(), @Quantity, 'Новый');
    
    -- Возвращаем ID созданного заказа
    SELECT SCOPE_IDENTITY() AS NewOrderId;
END;
GO

EXEC CreateSupplyOrder @IdSupplier = 1, @IdProduct = 1, @Quantity = 500;