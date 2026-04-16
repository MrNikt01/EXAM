-- Билет 30: Библиотека (книги, читатели, выдача, возврат)

CREATE TABLE LibraryBook (
    IdBook INT PRIMARY KEY IDENTITY(1,1),
    Title NVARCHAR(200) NOT NULL,
    Author NVARCHAR(100) NOT NULL,
    ISBN NVARCHAR(20) UNIQUE NOT NULL,
    IsAvailable BIT DEFAULT 1
);

CREATE TABLE Reader2 (
    IdReader INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Phone NVARCHAR(17) UNIQUE NOT NULL,
    Email NVARCHAR(50) UNIQUE
);

CREATE TABLE LibraryLoan (
    IdLoan INT PRIMARY KEY IDENTITY(1,1),
    IdBook INT NOT NULL FOREIGN KEY REFERENCES LibraryBook(IdBook),
    IdReader INT NOT NULL FOREIGN KEY REFERENCES Reader2(IdReader),
    LoanDate DATE NOT NULL DEFAULT GETDATE(),
    ReturnDate DATE NULL
);

INSERT INTO LibraryBook (Title, Author, ISBN, IsAvailable) VALUES
('Война и мир', 'Лев Толстой', '978-5-17-1', 0),
('Преступление и наказание', 'Ф. Достоевский', '978-5-17-2', 1),
('Мастер и Маргарита', 'М. Булгаков', '978-5-17-3', 1);

INSERT INTO Reader2 (LastName, FirstName, Phone, Email) VALUES
('Иванов', 'Иван', '+79161235700', 'ivan@lib.ru'),
('Петрова', 'Мария', '+79161235701', 'maria@lib.ru');

INSERT INTO LibraryLoan (IdBook, IdReader, LoanDate, ReturnDate) VALUES
(1, 1, '2025-03-01', NULL),
(2, 1, '2025-03-10', '2025-03-20'),
(3, 2, '2025-03-15', NULL);

-- Подзапрос: список книг, доступных для выдачи
SELECT Title, Author, ISBN FROM LibraryBook WHERE IsAvailable = 1;

-- Триггер: при возврате книги обновляем доступность и логируем
CREATE TABLE LoanReturnLog (
    LogId INT IDENTITY PRIMARY KEY,
    LoanId INT,
    BookTitle NVARCHAR(200),
    ReaderName NVARCHAR(150),
    ReturnDate DATE,
    LogDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Loan_Return2
ON LibraryLoan
AFTER UPDATE
AS
BEGIN
    INSERT INTO LoanReturnLog (LoanId, BookTitle, ReaderName, ReturnDate)
    SELECT i.IdLoan, b.Title, r.LastName + ' ' + r.FirstName, i.ReturnDate
    FROM inserted i
    INNER JOIN deleted d ON i.IdLoan = d.IdLoan
    INNER JOIN LibraryBook b ON i.IdBook = b.IdBook
    INNER JOIN Reader2 r ON i.IdReader = r.IdReader
    WHERE d.ReturnDate IS NULL AND i.ReturnDate IS NOT NULL;
    
    UPDATE LibraryBook SET IsAvailable = 1
    WHERE IdBook IN (SELECT IdBook FROM inserted WHERE ReturnDate IS NOT NULL);
END;
GO

-- Процедура: оформление возврата книги
CREATE PROCEDURE ReturnBook2
    @IdLoan INT
AS
BEGIN
    UPDATE LibraryLoan
    SET ReturnDate = GETDATE()
    WHERE IdLoan = @IdLoan AND ReturnDate IS NULL;
END;
GO

EXEC ReturnBook2 @IdLoan = 1;