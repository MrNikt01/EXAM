-- Билет 16: Онлайн-кинотеатр (пользователи, фильмы, просмотры, подписки)

CREATE TABLE CinemaUser (
    IdUser INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    Email NVARCHAR(50) UNIQUE NOT NULL,
    SubscriptionStart DATE,
    SubscriptionEnd DATE
);

CREATE TABLE Film (
    IdFilm INT PRIMARY KEY IDENTITY(1,1),
    Title NVARCHAR(200) UNIQUE NOT NULL,
    DurationMinutes INT NOT NULL,
    ReleaseYear INT NOT NULL
);

CREATE TABLE ViewHistory (
    IdView INT PRIMARY KEY IDENTITY(1,1),
    IdUser INT NOT NULL FOREIGN KEY REFERENCES CinemaUser(IdUser),
    IdFilm INT NOT NULL FOREIGN KEY REFERENCES Film(IdFilm),
    ViewDate DATETIME NOT NULL DEFAULT GETDATE(),
    WatchedSeconds INT NOT NULL
);

INSERT INTO CinemaUser (LastName, FirstName, Email, SubscriptionStart, SubscriptionEnd) VALUES
('Иванов', 'Иван', 'ivan@cinema.ru', '2025-01-01', '2025-12-31'),
('Петрова', 'Ольга', 'olga@cinema.ru', '2025-02-01', '2025-11-30'),
('Сидоров', 'Алексей', 'alex@cinema.ru', NULL, NULL);

INSERT INTO Film (Title, DurationMinutes, ReleaseYear) VALUES
('Дюна: Часть вторая', 166, 2024),
('Оппенгеймер', 180, 2023),
('Барби', 114, 2023);

INSERT INTO ViewHistory (IdUser, IdFilm, ViewDate, WatchedSeconds) VALUES
(1, 1, DATEADD(DAY, -2, GETDATE()), 9960),
(1, 2, DATEADD(DAY, -10, GETDATE()), 10800),
(2, 3, DATEADD(DAY, -5, GETDATE()), 6840),
(2, 1, DATEADD(DAY, -1, GETDATE()), 5000);

-- Подзапрос: список фильмов, просмотренных конкретным пользователем за последнюю неделю
DECLARE @UserId INT = 1;
SELECT DISTINCT f.Title
FROM Film f
WHERE f.IdFilm IN (
    SELECT vh.IdFilm
    FROM ViewHistory vh
    WHERE vh.IdUser = @UserId
      AND vh.ViewDate >= DATEADD(DAY, -7, GETDATE())
);

-- Триггер для ViewHistory (история просмотров)
CREATE TABLE ViewHistoryHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    ViewId INT,
    IdUser INT,
    IdFilm INT,
    ViewDate DATETIME,
    WatchedSeconds INT,
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_ViewHistory_Audit
ON ViewHistory
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO ViewHistoryHistory (ViewId, IdUser, IdFilm, ViewDate, WatchedSeconds, ChangeType)
    SELECT i.IdView, i.IdUser, i.IdFilm, i.ViewDate, i.WatchedSeconds, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdView = i.IdView);
    
    INSERT INTO ViewHistoryHistory (ViewId, IdUser, IdFilm, ViewDate, WatchedSeconds, ChangeType)
    SELECT d.IdView, d.IdUser, d.IdFilm, d.ViewDate, d.WatchedSeconds, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdView = d.IdView);
    
    INSERT INTO ViewHistoryHistory (ViewId, IdUser, IdFilm, ViewDate, WatchedSeconds, ChangeType)
    SELECT d.IdView, d.IdUser, d.IdFilm, d.ViewDate, d.WatchedSeconds, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdView = i.IdView;
    
    INSERT INTO ViewHistoryHistory (ViewId, IdUser, IdFilm, ViewDate, WatchedSeconds, ChangeType)
    SELECT i.IdView, i.IdUser, i.IdFilm, i.ViewDate, i.WatchedSeconds, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdView = d.IdView;
END;
GO

-- Процедура: сумма всех просмотров конкретного фильма за определённый период
CREATE PROCEDURE GetFilmViewsCount
    @IdFilm INT,
    @StartDate DATETIME,
    @EndDate DATETIME
AS
BEGIN
    SELECT COUNT(*) AS TotalViews,
           SUM(WatchedSeconds) AS TotalWatchedSeconds
    FROM ViewHistory
    WHERE IdFilm = @IdFilm
      AND ViewDate BETWEEN @StartDate AND @EndDate;
END;
GO

EXEC GetFilmViewsCount @IdFilm = 1, @StartDate = '2025-04-01', @EndDate = '2025-04-15';