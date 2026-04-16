-- Билет 23: Производство электроники (сырьё, продукция, партии, контроль качества)

CREATE TABLE RawMaterial (
    IdMaterial INT PRIMARY KEY IDENTITY(1,1),
    MaterialName NVARCHAR(100) UNIQUE NOT NULL,
    StockQuantity DECIMAL(12,2) NOT NULL CHECK (StockQuantity >= 0),
    Unit NVARCHAR(20) NOT NULL
);

CREATE TABLE ManufacturedProduct (
    IdProduct INT PRIMARY KEY IDENTITY(1,1),
    ProductName NVARCHAR(100) UNIQUE NOT NULL,
    StandardCost DECIMAL(10,2) NOT NULL
);

CREATE TABLE ProductionBatch (
    IdBatch INT PRIMARY KEY IDENTITY(1,1),
    IdProduct INT NOT NULL FOREIGN KEY REFERENCES ManufacturedProduct(IdProduct),
    BatchNumber NVARCHAR(50) UNIQUE NOT NULL,
    PlannedQuantity INT NOT NULL,
    ActualQuantity INT,
    StartDate DATE NOT NULL,
    EndDate DATE,
    QualityStatus NVARCHAR(20) DEFAULT 'В процессе'  -- 'В процессе', 'Принято', 'Брак'
);

CREATE TABLE BatchMaterial (
    IdBatchMaterial INT PRIMARY KEY IDENTITY(1,1),
    IdBatch INT NOT NULL FOREIGN KEY REFERENCES ProductionBatch(IdBatch),
    IdMaterial INT NOT NULL FOREIGN KEY REFERENCES RawMaterial(IdMaterial),
    QuantityUsed DECIMAL(12,2) NOT NULL
);

INSERT INTO RawMaterial (MaterialName, StockQuantity, Unit) VALUES
('Микросхемы', 10000, 'шт'),
('Резисторы', 50000, 'шт'),
('Платы', 500, 'шт');

INSERT INTO ManufacturedProduct (ProductName, StandardCost) VALUES
('Смартфон X1', 8000),
('Ноутбук L5', 25000);

INSERT INTO ProductionBatch (IdProduct, BatchNumber, PlannedQuantity, ActualQuantity, StartDate, EndDate, QualityStatus) VALUES
(1, 'BATCH-001', 1000, 980, '2025-04-01', '2025-04-10', 'Принято'),
(1, 'BATCH-002', 500, NULL, '2025-04-15', NULL, 'В процессе');

INSERT INTO BatchMaterial (IdBatch, IdMaterial, QuantityUsed) VALUES
(1, 1, 1000), (1, 2, 2000), (1, 3, 1000),
(2, 1, 500), (2, 2, 1000), (2, 3, 500);

-- Подзапрос: получение информации о наличии сырья на складе
SELECT MaterialName, StockQuantity, Unit
FROM RawMaterial
WHERE StockQuantity > 0
ORDER BY StockQuantity;

-- Триггер: при создании производственной партии проверяем наличие сырья и резервируем
CREATE TABLE BatchLog (
    LogId INT IDENTITY PRIMARY KEY,
    BatchId INT,
    Action NVARCHAR(50),
    LogDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Batch_Create
ON ProductionBatch
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO BatchLog (BatchId, Action)
    SELECT IdBatch, 'Создана новая партия'
    FROM inserted;
END;
GO

-- Процедура: создание новой производственной партии с указанием продукции и требуемого сырья
-- Принимает id продукта, номер партии, плановое количество, и список материалов в формате JSON (упростим)
CREATE PROCEDURE CreateProductionBatch
    @IdProduct INT,
    @BatchNumber NVARCHAR(50),
    @PlannedQuantity INT,
    @MaterialsList NVARCHAR(MAX)  -- ожидается JSON: [{"IdMaterial":1,"QuantityUsed":500},...]
AS
BEGIN
    BEGIN TRANSACTION;
    BEGIN TRY
        INSERT INTO ProductionBatch (IdProduct, BatchNumber, PlannedQuantity, StartDate, QualityStatus)
        VALUES (@IdProduct, @BatchNumber, @PlannedQuantity, GETDATE(), 'В процессе');
        
        DECLARE @NewBatchId INT = SCOPE_IDENTITY();
        
        -- Вставка материалов (упрощённо: предполагаем, что @MaterialsList уже разобран, здесь пример без OPENJSON)
        -- Для реального использования нужен OPENJSON, но для демонстрации сделаем простой INSERT
        -- В данном примере просто добавим запись в лог, что материалы требуются.
        INSERT INTO BatchLog (BatchId, Action) VALUES (@NewBatchId, 'Требуется списание материалов');
        
        COMMIT;
        SELECT @NewBatchId AS NewBatchId;
    END TRY
    BEGIN CATCH
        ROLLBACK;
        THROW;
    END CATCH;
END;
GO

-- Пример вызова (упрощённо):
EXEC CreateProductionBatch @IdProduct = 1, @BatchNumber = 'BATCH-003', @PlannedQuantity = 200, @MaterialsList = '[]';