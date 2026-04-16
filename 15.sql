-- Билет 15: Библиотека (книги, читатели, выдача, возврат)

CREATE TABLE Book (
    IdBook INT PRIMARY KEY IDENTITY(1,1),
    Title NVARCHAR(200) NOT NULL,
    Author NVARCHAR(100) NOT NULL,
    ISBN NVARCHAR(20) UNIQUE NOT NULL,
    IsAvailable BIT DEFAULT 1
);

CREATE TABLE Reader (
    IdReader INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    Email NVARCHAR(50) UNIQUE
);

CREATE TABLE Loan (
    IdLoan INT PRIMARY KEY IDENTITY(1,1),
    IdBook INT NOT NULL FOREIGN KEY REFERENCES Book(IdBook),
    IdReader INT NOT NULL FOREIGN KEY REFERENCES Reader(IdReader),
    LoanDate DATE NOT NULL DEFAULT GETDATE(),
    ReturnDate DATE NULL
);

INSERT INTO Book (Title, Author, ISBN, IsAvailable) VALUES
('Война и мир', 'Лев Толстой', '978-5-17-1', 0),
('Преступление и наказание', 'Ф. Достоевский', '978-5-17-2', 1),
('Мастер и Маргарита', 'М. Булгаков', '978-5-17-3', 1);

INSERT INTO Reader (LastName, FirstName, Phone, Email) VALUES
('Иванов', 'Иван', '+79161234900', 'ivan@lib.ru'),
('Петрова', 'Мария', '+79161234901', 'maria@lib.ru');

INSERT INTO Loan (IdBook, IdReader, LoanDate, ReturnDate) VALUES
(1, 1, '2025-03-01', NULL),
(2, 1, '2025-03-10', '2025-03-20'),
(3, 2, '2025-03-15', NULL);

-- Подзапрос: список книг, доступных для выдачи (IsAvailable = 1)
SELECT Title, Author, ISBN
FROM Book
WHERE IsAvailable = 1;

-- Триггер: при возврате книги обновляем доступность и сохраняем историю возвратов
CREATE TABLE LoanHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    LoanId INT,
    IdBook INT,
    IdReader INT,
    LoanDate DATE,
    ReturnDate DATE,
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Loan_Return
ON Loan
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- Логируем факт возврата (когда ReturnDate становится не NULL)
    INSERT INTO LoanHistory (LoanId, IdBook, IdReader, LoanDate, ReturnDate, ChangeType)
    SELECT i.IdLoan, i.IdBook, i.IdReader, i.LoanDate, i.ReturnDate, 'RETURN'
    FROM inserted i
    INNER JOIN deleted d ON i.IdLoan = d.IdLoan
    WHERE d.ReturnDate IS NULL AND i.ReturnDate IS NOT NULL;
    
    -- Обновляем доступность книги
    UPDATE Book
    SET IsAvailable = 1
    WHERE IdBook IN (SELECT IdBook FROM inserted WHERE ReturnDate IS NOT NULL);
END;
GO

-- Процедура: оформление возврата книги
CREATE PROCEDURE ReturnBook
    @IdLoan INT
AS
BEGIN
    UPDATE Loan
    SET ReturnDate = GETDATE()
    WHERE IdLoan = @IdLoan AND ReturnDate IS NULL;
END;
GO

EXEC ReturnBook @IdLoan = 1;