-- Билет 10: Киностудия (фильмы, актёры, режиссёры, кассовые сборы)

CREATE TABLE Director (
    IdDirector INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    BirthDate DATE
);

CREATE TABLE Actor (
    IdActor INT PRIMARY KEY IDENTITY(1,1),
    LastName NVARCHAR(75) NOT NULL,
    FirstName NVARCHAR(75) NOT NULL,
    BirthDate DATE
);

CREATE TABLE Movie (
    IdMovie INT PRIMARY KEY IDENTITY(1,1),
    Title NVARCHAR(200) UNIQUE NOT NULL,
    ReleaseYear INT NOT NULL,
    IdDirector INT NOT NULL FOREIGN KEY REFERENCES Director(IdDirector),
    BoxOfficeUSA DECIMAL(12,2) NOT NULL   -- сборы в США
);

CREATE TABLE MovieActor (
    IdMovieActor INT PRIMARY KEY IDENTITY(1,1),
    IdMovie INT NOT NULL FOREIGN KEY REFERENCES Movie(IdMovie),
    IdActor INT NOT NULL FOREIGN KEY REFERENCES Actor(IdActor)
);

INSERT INTO Director (LastName, FirstName, BirthDate) VALUES
('Нолан', 'Кристофер', '1970-07-30'),
('Тарантино', 'Квентин', '1963-03-27');

INSERT INTO Actor (LastName, FirstName, BirthDate) VALUES
('ДиКаприо', 'Леонардо', '1974-11-11'),
('Круз', 'Том', '1962-07-03'),
('Джонсон', 'Дуэйн', '1972-05-02');

INSERT INTO Movie (Title, ReleaseYear, IdDirector, BoxOfficeUSA) VALUES
('Начало', 2010, 1, 292000000),
('Джанго освобожденный', 2012, 2, 162800000),
('Тёмный рыцарь', 2008, 1, 534000000);

INSERT INTO MovieActor (IdMovie, IdActor) VALUES
(1, 1), (1, 2),
(2, 1), (2, 3),
(3, 1), (3, 2);

-- Подзапрос: фильмы режиссёра, чей фильм собрал наибольшие кассовые сборы в США
DECLARE @TopDirectorId INT = (SELECT TOP 1 IdDirector FROM Movie ORDER BY BoxOfficeUSA DESC);
SELECT Title, ReleaseYear, BoxOfficeUSA
FROM Movie
WHERE IdDirector = @TopDirectorId;

-- Триггер для Movie
CREATE TABLE MovieHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    MovieId INT,
    Title NVARCHAR(200),
    ReleaseYear INT,
    IdDirector INT,
    BoxOfficeUSA DECIMAL(12,2),
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Movie_Audit
ON Movie
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO MovieHistory (MovieId, Title, ReleaseYear, IdDirector, BoxOfficeUSA, ChangeType)
    SELECT i.IdMovie, i.Title, i.ReleaseYear, i.IdDirector, i.BoxOfficeUSA, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdMovie = i.IdMovie);
    
    INSERT INTO MovieHistory (MovieId, Title, ReleaseYear, IdDirector, BoxOfficeUSA, ChangeType)
    SELECT d.IdMovie, d.Title, d.ReleaseYear, d.IdDirector, d.BoxOfficeUSA, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdMovie = d.IdMovie);
    
    INSERT INTO MovieHistory (MovieId, Title, ReleaseYear, IdDirector, BoxOfficeUSA, ChangeType)
    SELECT d.IdMovie, d.Title, d.ReleaseYear, d.IdDirector, d.BoxOfficeUSA, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdMovie = i.IdMovie;
    
    INSERT INTO MovieHistory (MovieId, Title, ReleaseYear, IdDirector, BoxOfficeUSA, ChangeType)
    SELECT i.IdMovie, i.Title, i.ReleaseYear, i.IdDirector, i.BoxOfficeUSA, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdMovie = d.IdMovie;
END;
GO

-- Процедура: список фильмов актёра, отсортированный по году
CREATE PROCEDURE GetActorFilms
    @IdActor INT
AS
BEGIN
    SELECT m.Title, m.ReleaseYear
    FROM Movie m
    JOIN MovieActor ma ON m.IdMovie = ma.IdMovie
    WHERE ma.IdActor = @IdActor
    ORDER BY m.ReleaseYear;
END;
GO

EXEC GetActorFilms @IdActor = 1;