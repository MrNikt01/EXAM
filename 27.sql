-- Билет 27: Музей (экспонаты, выставки, билеты, посетители)

CREATE TABLE Exhibit (
    IdExhibit INT PRIMARY KEY IDENTITY(1,1),
    Name NVARCHAR(200) NOT NULL,
    Artist NVARCHAR(100),
    YearCreated INT,
    IsOnDisplay BIT DEFAULT 1
);

CREATE TABLE Exhibition (
    IdExhibition INT PRIMARY KEY IDENTITY(1,1),
    Title NVARCHAR(200) NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL
);

CREATE TABLE ExhibitPlacement (
    IdPlacement INT PRIMARY KEY IDENTITY(1,1),
    IdExhibit INT NOT NULL FOREIGN KEY REFERENCES Exhibit(IdExhibit),
    IdExhibition INT NOT NULL FOREIGN KEY REFERENCES Exhibition(IdExhibition),
    HallNumber INT
);

CREATE TABLE Ticket (
    IdTicket INT PRIMARY KEY IDENTITY(1,1),
    IdExhibition INT NOT NULL FOREIGN KEY REFERENCES Exhibition(IdExhibition),
    SaleDate DATE NOT NULL DEFAULT GETDATE(),
    Price DECIMAL(10,2) NOT NULL,
    VisitorType NVARCHAR(20) DEFAULT 'Взрослый'
);

INSERT INTO Exhibit (Name, Artist, YearCreated, IsOnDisplay) VALUES
('Мона Лиза', 'Леонардо да Винчи', 1503, 1),
('Звездная ночь', 'Ван Гог', 1889, 1);

INSERT INTO Exhibition (Title, StartDate, EndDate) VALUES
('Шедевры Ренессанса', '2025-04-01', '2025-06-30'),
('Импрессионизм', '2025-05-01', '2025-07-31');

INSERT INTO ExhibitPlacement (IdExhibit, IdExhibition, HallNumber) VALUES
(1, 1, 1), (2, 2, 2);

INSERT INTO Ticket (IdExhibition, SaleDate, Price, VisitorType) VALUES
(1, '2025-04-15', 500, 'Взрослый'),
(1, '2025-04-16', 300, 'Льготный'),
(2, '2025-05-01', 600, 'Взрослый');

-- Подзапрос: получить количество проданных билетов за день
DECLARE @TargetDate DATE = '2025-04-15';
SELECT COUNT(*) AS TicketsSold, SUM(Price) AS TotalRevenue
FROM Ticket
WHERE SaleDate = @TargetDate;

-- Триггер: при продаже билета сохраняем лог (можно также проверять доступность выставки)
CREATE TABLE TicketSalesLog (
    LogId INT IDENTITY PRIMARY KEY,
    TicketId INT,
    ExhibitionTitle NVARCHAR(200),
    SaleDate DATE,
    Price DECIMAL(10,2),
    LogDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Ticket_Insert
ON Ticket
AFTER INSERT
AS
BEGIN
    INSERT INTO TicketSalesLog (TicketId, ExhibitionTitle, SaleDate, Price)
    SELECT i.IdTicket, e.Title, i.SaleDate, i.Price
    FROM inserted i
    JOIN Exhibition e ON i.IdExhibition = e.IdExhibition;
END;
GO

-- Процедура: обновление расписания выставок (изменение дат)
CREATE PROCEDURE UpdateExhibitionDates
    @IdExhibition INT,
    @NewStartDate DATE,
    @NewEndDate DATE
AS
BEGIN
    UPDATE Exhibition
    SET StartDate = @NewStartDate, EndDate = @NewEndDate
    WHERE IdExhibition = @IdExhibition;
END;
GO

EXEC UpdateExhibitionDates @IdExhibition = 1, @NewStartDate = '2025-04-10', @NewEndDate = '2025-07-10';