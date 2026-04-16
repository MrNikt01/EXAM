-- Билет 28: Строительная компания (проекты, этапы, материалы, сотрудники) - полный аналог билета 13

CREATE TABLE ConstrProject (
    IdProject INT PRIMARY KEY IDENTITY(1,1),
    ProjectName NVARCHAR(200) NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE,
    Status NVARCHAR(50) NOT NULL
);

CREATE TABLE ConstrStage (
    IdStage INT PRIMARY KEY IDENTITY(1,1),
    IdProject INT NOT NULL FOREIGN KEY REFERENCES ConstrProject(IdProject),
    StageName NVARCHAR(100) NOT NULL,
    PlannedStart DATE NOT NULL,
    PlannedEnd DATE NOT NULL,
    ActualStart DATE,
    ActualEnd DATE
);

CREATE TABLE ConstrMaterial (
    IdMaterial INT PRIMARY KEY IDENTITY(1,1),
    MaterialName NVARCHAR(100) UNIQUE NOT NULL,
    UnitPrice DECIMAL(10,2) NOT NULL
);

CREATE TABLE ProjectMaterialUsage (
    IdUsage INT PRIMARY KEY IDENTITY(1,1),
    IdProject INT NOT NULL FOREIGN KEY REFERENCES ConstrProject(IdProject),
    IdMaterial INT NOT NULL FOREIGN KEY REFERENCES ConstrMaterial(IdMaterial),
    Quantity DECIMAL(12,2) NOT NULL
);

INSERT INTO ConstrProject (ProjectName, StartDate, EndDate, Status) VALUES
('Жилой комплекс "Солнечный"', '2025-01-10', NULL, 'Активен'),
('Торговый центр "Молл"', '2024-06-01', '2025-03-20', 'Завершён');

INSERT INTO ConstrStage (IdProject, StageName, PlannedStart, PlannedEnd, ActualStart, ActualEnd) VALUES
(1, 'Фундамент', '2025-01-10', '2025-02-10', '2025-01-10', '2025-02-05'),
(1, 'Стены', '2025-02-11', '2025-03-15', '2025-02-10', NULL);

INSERT INTO ConstrMaterial (MaterialName, UnitPrice) VALUES
('Цемент', 500), ('Кирпич', 15), ('Арматура', 80);

INSERT INTO ProjectMaterialUsage (IdProject, IdMaterial, Quantity) VALUES
(1, 1, 1000), (1, 2, 20000), (2, 1, 500);

-- Подзапрос: список текущих проектов и их статус
SELECT ProjectName, Status FROM ConstrProject WHERE Status = 'Активен';

-- Триггер: история завершения этапов
CREATE TABLE StageCompletionLog (
    LogId INT IDENTITY PRIMARY KEY,
    StageId INT,
    ProjectName NVARCHAR(200),
    StageName NVARCHAR(100),
    CompletionDate DATE,
    LogDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Stage_Complete
ON ConstrStage
AFTER UPDATE
AS
BEGIN
    INSERT INTO StageCompletionLog (StageId, ProjectName, StageName, CompletionDate)
    SELECT i.IdStage, p.ProjectName, i.StageName, i.ActualEnd
    FROM inserted i
    INNER JOIN deleted d ON i.IdStage = d.IdStage
    INNER JOIN ConstrProject p ON i.IdProject = p.IdProject
    WHERE d.ActualEnd IS NULL AND i.ActualEnd IS NOT NULL;
END;
GO

-- Процедура: оформление окончания этапа строительства
CREATE PROCEDURE CompleteStage
    @IdStage INT,
    @CompletionDate DATE = NULL
AS
BEGIN
    IF @CompletionDate IS NULL SET @CompletionDate = GETDATE();
    UPDATE ConstrStage SET ActualEnd = @CompletionDate WHERE IdStage = @IdStage;
END;
GO

EXEC CompleteStage @IdStage = 2;