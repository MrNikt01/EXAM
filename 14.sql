-- Билет 14: Страховая компания (полисы, страховые случаи, выплаты)

CREATE TABLE InsuranceClient (
    IdClient INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL
);

CREATE TABLE Policy (
    IdPolicy INT PRIMARY KEY IDENTITY(1,1),
    IdClient INT NOT NULL FOREIGN KEY REFERENCES InsuranceClient(IdClient),
    PolicyNumber NVARCHAR(50) UNIQUE NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL,
    Premium DECIMAL(12,2) NOT NULL,
    Status NVARCHAR(20) DEFAULT 'Активен'
);

CREATE TABLE InsuranceCase (
    IdCase INT PRIMARY KEY IDENTITY(1,1),
    IdPolicy INT NOT NULL FOREIGN KEY REFERENCES Policy(IdPolicy),
    CaseDate DATE NOT NULL,
    Amount DECIMAL(12,2) NOT NULL,
    Description NVARCHAR(200)
);

INSERT INTO InsuranceClient (LastName, FirstName, Phone) VALUES
('Иванов', 'Иван', '+79161234800'),
('Петрова', 'Елена', '+79161234801');

INSERT INTO Policy (IdClient, PolicyNumber, StartDate, EndDate, Premium, Status) VALUES
(1, 'POL-001', '2024-01-01', '2025-01-01', 15000, 'Завершён'),
(1, 'POL-002', '2025-02-01', '2026-02-01', 18000, 'Активен'),
(2, 'POL-003', '2024-06-01', '2025-06-01', 12000, 'Активен');

INSERT INTO InsuranceCase (IdPolicy, CaseDate, Amount, Description) VALUES
(2, DATEADD(MONTH, -2, GETDATE()), 50000, 'ДТП'),
(2, DATEADD(MONTH, -1, GETDATE()), 20000, 'Угон'),
(3, DATEADD(MONTH, -5, GETDATE()), 30000, 'Пожар');

-- Подзапрос: список страховых случаев за последние полгода
SELECT c.CaseDate, c.Amount, c.Description, p.PolicyNumber
FROM InsuranceCase c
JOIN Policy p ON c.IdPolicy = p.IdPolicy
WHERE c.CaseDate >= DATEADD(MONTH, -6, GETDATE());

-- Триггер для Policy (история изменения статуса)
CREATE TABLE PolicyHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    PolicyId INT,
    Status NVARCHAR(20),
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Policy_Audit
ON Policy
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO PolicyHistory (PolicyId, Status, ChangeType)
    SELECT i.IdPolicy, i.Status, 'UPDATE_STATUS'
    FROM inserted i
    INNER JOIN deleted d ON i.IdPolicy = d.IdPolicy
    WHERE i.Status != d.Status;
END;
GO

-- Процедура: оформление завершения срока действия полиса
CREATE PROCEDURE TerminatePolicy
    @IdPolicy INT
AS
BEGIN
    UPDATE Policy
    SET Status = 'Завершён', EndDate = GETDATE()
    WHERE IdPolicy = @IdPolicy AND Status = 'Активен';
END;
GO

EXEC TerminatePolicy @IdPolicy = 3;