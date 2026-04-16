-- Билет 29: Страховая компания (полисы, страховые случаи, выплаты)

CREATE TABLE InsuranceClient2 (
    IdClient INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL
);

CREATE TABLE Policy2 (
    IdPolicy INT PRIMARY KEY IDENTITY(1,1),
    IdClient INT NOT NULL FOREIGN KEY REFERENCES InsuranceClient2(IdClient),
    PolicyNumber NVARCHAR(50) UNIQUE NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL,
    Premium DECIMAL(12,2) NOT NULL,
    Status NVARCHAR(20) DEFAULT 'Активен'
);

CREATE TABLE InsuranceCase2 (
    IdCase INT PRIMARY KEY IDENTITY(1,1),
    IdPolicy INT NOT NULL FOREIGN KEY REFERENCES Policy2(IdPolicy),
    CaseDate DATE NOT NULL,
    Amount DECIMAL(12,2) NOT NULL,
    Description NVARCHAR(200)
);

INSERT INTO InsuranceClient2 (LastName, FirstName, Phone) VALUES
('Иванов', 'Иван', '+79161235600'),
('Петрова', 'Елена', '+79161235601');

INSERT INTO Policy2 (IdClient, PolicyNumber, StartDate, EndDate, Premium, Status) VALUES
(1, 'POL-001', '2024-01-01', '2025-01-01', 15000, 'Завершён'),
(1, 'POL-002', '2025-02-01', '2026-02-01', 18000, 'Активен');

INSERT INTO InsuranceCase2 (IdPolicy, CaseDate, Amount, Description) VALUES
(2, DATEADD(MONTH, -2, GETDATE()), 50000, 'ДТП'),
(2, DATEADD(MONTH, -1, GETDATE()), 20000, 'Угон');

-- Подзапрос: список страховых случаев за последние полгода
SELECT c.CaseDate, c.Amount, c.Description, p.PolicyNumber
FROM InsuranceCase2 c
JOIN Policy2 p ON c.IdPolicy = p.IdPolicy
WHERE c.CaseDate >= DATEADD(MONTH, -6, GETDATE());

-- Триггер: история изменения статуса полиса
CREATE TABLE PolicyStatusLog (
    LogId INT IDENTITY PRIMARY KEY,
    PolicyId INT,
    OldStatus NVARCHAR(20),
    NewStatus NVARCHAR(20),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_PolicyStatus
ON Policy2
AFTER UPDATE
AS
BEGIN
    INSERT INTO PolicyStatusLog (PolicyId, OldStatus, NewStatus)
    SELECT d.IdPolicy, d.Status, i.Status
    FROM deleted d
    INNER JOIN inserted i ON d.IdPolicy = i.IdPolicy
    WHERE d.Status != i.Status;
END;
GO

-- Процедура: оформление завершения срока действия полиса
CREATE PROCEDURE TerminatePolicy2
    @IdPolicy INT
AS
BEGIN
    UPDATE Policy2
    SET Status = 'Завершён', EndDate = GETDATE()
    WHERE IdPolicy = @IdPolicy AND Status = 'Активен';
END;
GO

EXEC TerminatePolicy2 @IdPolicy = 2;