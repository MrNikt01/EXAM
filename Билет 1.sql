--create database Sam1;

--use Sam1;

--create table Country
--(
--IdCountry int primary key identity(1,1),
--NameCountry nvarchar(100) unique
--);

--create table Region
--(
--IdRegion int primary key identity(1,1),
--NameRegion nvarchar(100) unique
--);

--create table City
--(
--IdCity int primary key identity(1,1),
--NameCity nvarchar(100) unique
--);

--create table Street
--(
--IdStreet int primary key identity(1,1),
--NameStreet nvarchar(100) unique
--);


--Create table [Address]
--(
--IdAddress int primary key identity(1,1),
--IdCountry int references Country(IdCountry) not null unique,
--IdRegion int references Region(IdRegion) not null unique,
--IdCity int references City(IdCity) not null unique,
--IdStreet int references Street(IdStreet) not null unique,
--House nvarchar(50) unique
--);

--create table Store
--(
--IdStore int primary key identity(1,1),
--NameStore nvarchar(100) not null,
--IdAddress int references [Address](IdAddress) not null unique
--);

--create table Employee
--(
--IdEmployee int primary key identity(1,1),
--LastName nvarchar(75) not null,
--FirstName nvarchar(75) not null,
--MiddleName nvarchar(75),
--Phone nvarchar(17) unique not null,
--Email nvarchar(50) unique not null,
--IdStore int references Store(IdStore) not null
--);

--create table Category
--(
--IdCategory int primary key identity(1,1),
--NameCategory nvarchar(45) unique not null
--)

--create table Item
--(
--IdItem int primary key identity(1,1),
--NameItem nvarchar(100) unique not null,
--IdCategory int references Category(IdCategory) not null,
--Price decimal(10,2) not null
--)

--create table Sklad
--(
--IdSklad int primary key identity(1,1),
--IdStore int references Store(IdStore) not null,
--IdItem int references Item(IdItem) not null,
--Quantity int not null
--)

--create table Sale
--(
--IdSale int primary key identity(1,1),
--IdItem int references Item(IdItem) not null,
--IdStore int references Store(IdStore) not null,
--Quantity int not null,
--Amount decimal(10,2) not null,
--SaleDate date not null
--)

--create table Report
--(
--IdReport int primary key identity(1,1),
--NameReport nvarchar(50) not null,
--IdStore int references Store(IdStore) not null,
--DateReport date not null,
--TotalSalesAmount decimal(15,2) not null,
--TotalItemsSold int not null,
--GeneratedAt datetime default getdate()
--)

---- Подзапрос: находим StoreId с максимальным суммарным количеством проданных товаров за последние 30 дней
--DECLARE @LastMonthStart DATE = DATEADD(MONTH, -1, GETDATE());

--SELECT 
--    e.LastName + ' ' + e.FirstName + ISNULL(' ' + e.MiddleName, '') AS FullName,
--    e.Phone,
--    e.Email
--FROM Employee e
--WHERE e.IdStore = (
--    SELECT TOP 1 s.IdStore
--    FROM Sale s
--    WHERE s.SaleDate >= @LastMonthStart
--    GROUP BY s.IdStore
--    ORDER BY SUM(s.Quantity) DESC
--);

-- Таблица для хранения истории изменений в продажах
--CREATE TABLE SaleHistory (
--    HistoryId INT IDENTITY PRIMARY KEY,
--    SaleId INT,
--    IdItem INT,
--    IdStore INT,
--    Quantity INT,
--    Amount DECIMAL(10,2),
--    SaleDate DATE,
--    ChangeType VARCHAR(10),     -- 'INSERT', 'UPDATE_OLD', 'UPDATE_NEW', 'DELETE'
--    ChangeDateTime DATETIME DEFAULT GETDATE(),
--    ChangedBy NVARCHAR(100) DEFAULT SUSER_NAME()
--);
--GO

-- Триггер на INSERT, UPDATE, DELETE
--CREATE TRIGGER trg_Sale_Audit
--ON Sale
--AFTER INSERT, UPDATE, DELETE
--AS
--BEGIN
--    SET NOCOUNT ON;
    
--    -- INSERT
--    INSERT INTO SaleHistory (SaleId, IdItem, IdStore, Quantity, Amount, SaleDate, ChangeType)
--    SELECT i.IdSale, i.IdItem, i.IdStore, i.Quantity, i.Amount, i.SaleDate, 'INSERT'
--    FROM inserted i
--    WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdSale = i.IdSale);
    
--    -- DELETE
--    INSERT INTO SaleHistory (SaleId, IdItem, IdStore, Quantity, Amount, SaleDate, ChangeType)
--    SELECT d.IdSale, d.IdItem, d.IdStore, d.Quantity, d.Amount, d.SaleDate, 'DELETE'
--    FROM deleted d
--    WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdSale = d.IdSale);
    
--    -- UPDATE (старые значения)
--    INSERT INTO SaleHistory (SaleId, IdItem, IdStore, Quantity, Amount, SaleDate, ChangeType)
--    SELECT d.IdSale, d.IdItem, d.IdStore, d.Quantity, d.Amount, d.SaleDate, 'UPDATE_OLD'
--    FROM deleted d
--    INNER JOIN inserted i ON d.IdSale = i.IdSale;
    
--    -- UPDATE (новые значения)
--    INSERT INTO SaleHistory (SaleId, IdItem, IdStore, Quantity, Amount, SaleDate, ChangeType)
--    SELECT i.IdSale, i.IdItem, i.IdStore, i.Quantity, i.Amount, i.SaleDate, 'UPDATE_NEW'
--    FROM inserted i
--    INNER JOIN deleted d ON i.IdSale = d.IdSale;
--END;
--GO

---- Вставка новой продажи
--INSERT INTO Sale (IdItem, IdStore, Quantity, Amount, SaleDate)
--VALUES (1, 2, 3, 75000, GETDATE());

---- Обновление (увеличим количество)
--UPDATE Sale SET Quantity = 5, Amount = 125000 WHERE IdSale = (SELECT MAX(IdSale) FROM Sale);

---- Удаление
--DELETE FROM Sale WHERE IdSale = (SELECT MAX(IdSale) FROM Sale);

---- Посмотреть историю
--SELECT * FROM SaleHistory;

--CREATE PROCEDURE GetSalesSum
--    @IdItem INT,
--    @IdStore INT,
--    @Days INT = 30
--AS
--BEGIN
--    SELECT ISNULL(SUM(Amount), 0) AS TotalAmount
--    FROM Sale
--    WHERE IdItem = @IdItem
--      AND IdStore = @IdStore
--      AND SaleDate >= DATEADD(DAY, -@Days, GETDATE());
--END;
--GO

--EXEC GetSalesSum @IdItem = 2, @IdStore = 1, @Days = 30;