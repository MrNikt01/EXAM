-- Билет 3: Банк (клиенты, счета, кредиты)

CREATE TABLE Client (
    IdClient INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    MiddleName NVARCHAR(75),
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    Email NVARCHAR(50) UNIQUE NOT NULL
);

CREATE TABLE Account (
    IdAccount INT PRIMARY KEY IDENTITY(1,1),
    IdClient INT NOT NULL FOREIGN KEY REFERENCES Client(IdClient),
    AccountType NVARCHAR(20) NOT NULL CHECK (AccountType IN ('Дебетовый', 'Кредитный')),
    Balance DECIMAL(15,2) NOT NULL CHECK (Balance >= 0)
);

CREATE TABLE Credit (
    IdCredit INT PRIMARY KEY IDENTITY(1,1),
    IdClient INT NOT NULL FOREIGN KEY REFERENCES Client(IdClient),
    Amount DECIMAL(15,2) NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL,
    Status NVARCHAR(20) DEFAULT 'Активен'
);

INSERT INTO Client (LastName, FirstName, MiddleName, Phone, Email) VALUES
('Иванов', 'Иван', 'Иванович', '+79161234580', 'ivanov@bank.ru'),
('Петрова', 'Ольга', 'Сергеевна', '+79161234581', 'petrova@bank.ru'),
('Сидоров', 'Алексей', 'Владимирович', '+79161234582', 'sidorov@bank.ru');

INSERT INTO Account (IdClient, AccountType, Balance) VALUES
(1, 'Дебетовый', 60000),
(1, 'Кредитный', 0),
(2, 'Дебетовый', 45000),
(3, 'Дебетовый', 120000);

INSERT INTO Credit (IdClient, Amount, StartDate, EndDate, Status) VALUES
(1, 500000, '2024-01-10', '2025-01-10', 'Активен'),
(2, 300000, '2024-06-15', '2025-06-15', 'Активен'),
(3, 1000000, '2023-12-01', '2024-12-01', 'Закрыт');

-- Подзапрос: клиенты с дебетовыми счетами > 50000
SELECT c.LastName + ' ' + c.FirstName AS FullName
FROM Client c
WHERE c.IdClient IN (
    SELECT a.IdClient
    FROM Account a
    WHERE a.AccountType = 'Дебетовый' AND a.Balance > 50000
);

-- Триггер для Account (история изменений)
CREATE TABLE AccountHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    AccountId INT,
    IdClient INT,
    AccountType NVARCHAR(20),
    Balance DECIMAL(15,2),
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE(),
    ChangedBy NVARCHAR(100) DEFAULT SUSER_NAME()
);
GO

CREATE TRIGGER trg_Account_Audit
ON Account
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO AccountHistory (AccountId, IdClient, AccountType, Balance, ChangeType)
    SELECT i.IdAccount, i.IdClient, i.AccountType, i.Balance, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdAccount = i.IdAccount);
    
    INSERT INTO AccountHistory (AccountId, IdClient, AccountType, Balance, ChangeType)
    SELECT d.IdAccount, d.IdClient, d.AccountType, d.Balance, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdAccount = d.IdAccount);
    
    INSERT INTO AccountHistory (AccountId, IdClient, AccountType, Balance, ChangeType)
    SELECT d.IdAccount, d.IdClient, d.AccountType, d.Balance, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdAccount = i.IdAccount;
    
    INSERT INTO AccountHistory (AccountId, IdClient, AccountType, Balance, ChangeType)
    SELECT i.IdAccount, i.IdClient, i.AccountType, i.Balance, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdAccount = d.IdAccount;
END;
GO

-- Процедура: активные кредиты клиента
CREATE PROCEDURE GetActiveCredits
    @IdClient INT
AS
BEGIN
    SELECT IdCredit, Amount, StartDate, EndDate, Status
    FROM Credit
    WHERE IdClient = @IdClient AND Status = 'Активен';
END;
GO

EXEC GetActiveCredits @IdClient = 1;