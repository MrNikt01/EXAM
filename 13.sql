-- Билет 13: Строительная компания (проекты, этапы, материалы, сотрудники)

CREATE TABLE ConstructionProject (
    IdProject INT PRIMARY KEY IDENTITY(1,1),
    ProjectName NVARCHAR(200) NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE,
    Status NVARCHAR(50) NOT NULL  -- 'Планирование', 'Активен', 'Завершён'
);

CREATE TABLE ProjectStage (
    IdStage INT PRIMARY KEY IDENTITY(1,1),
    IdProject INT NOT NULL FOREIGN KEY REFERENCES ConstructionProject(IdProject),
    StageName NVARCHAR(100) NOT NULL,
    PlannedStart DATE NOT NULL,
    PlannedEnd DATE NOT NULL,
    ActualStart DATE,
    ActualEnd DATE
);

CREATE TABLE Material (
    IdMaterial INT PRIMARY KEY IDENTITY(1,1),
    MaterialName NVARCHAR(100) UNIQUE NOT NULL,
    UnitPrice DECIMAL(10,2) NOT NULL
);

CREATE TABLE ProjectMaterial (
    IdProjectMaterial INT PRIMARY KEY IDENTITY(1,1),
    IdProject INT NOT NULL FOREIGN KEY REFERENCES ConstructionProject(IdProject),
    IdMaterial INT NOT NULL FOREIGN KEY REFERENCES Material(IdMaterial),
    Quantity DECIMAL(12,2) NOT NULL
);

INSERT INTO ConstructionProject (ProjectName, StartDate, EndDate, Status) VALUES
('Жилой комплекс "Солнечный"', '2025-01-10', NULL, 'Активен'),
('Торговый центр "Молл"', '2024-06-01', '2025-03-20', 'Завершён'),
('Офисное здание "Плаза"', '2025-03-01', NULL, 'Активен');

INSERT INTO ProjectStage (IdProject, StageName, PlannedStart, PlannedEnd, ActualStart, ActualEnd) VALUES
(1, 'Фундамент', '2025-01-10', '2025-02-10', '2025-01-10', '2025-02-05'),
(1, 'Стены', '2025-02-11', '2025-03-15', '2025-02-10', NULL),
(2, 'Отделка', '2025-02-01', '2025-03-20', '2025-02-01', '2025-03-18');

INSERT INTO Material (MaterialName, UnitPrice) VALUES
('Цемент', 500),
('Кирпич', 15),
('Арматура', 80);

INSERT INTO ProjectMaterial (IdProject, IdMaterial, Quantity) VALUES
(1, 1, 1000), (1, 2, 20000), (2, 1, 500), (3, 3, 3000);

-- Подзапрос: получить список текущих проектов и их статус
SELECT ProjectName, Status
FROM ConstructionProject
WHERE Status = 'Активен';

-- Триггер для ProjectStage (история завершения этапов)
CREATE TABLE ProjectStageHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    StageId INT,
    IdProject INT,
    StageName NVARCHAR(100),
    ActualEnd DATE,
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_ProjectStage_Audit
ON ProjectStage
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- Логируем изменение даты фактического окончания этапа
    INSERT INTO ProjectStageHistory (StageId, IdProject, StageName, ActualEnd, ChangeType)
    SELECT i.IdStage, i.IdProject, i.StageName, i.ActualEnd, 'UPDATE_NEW'
    FROM inserted i
    INNER JOIN deleted d ON i.IdStage = d.IdStage
    WHERE ISNULL(i.ActualEnd, '1900-01-01') != ISNULL(d.ActualEnd, '1900-01-01');
END;
GO

-- Процедура: оформление окончания этапа строительства
CREATE PROCEDURE CompleteConstructionStage
    @IdStage INT,
    @CompletionDate DATE = NULL
AS
BEGIN
    IF @CompletionDate IS NULL SET @CompletionDate = GETDATE();
    UPDATE ProjectStage
    SET ActualEnd = @CompletionDate
    WHERE IdStage = @IdStage;
END;
GO

EXEC CompleteConstructionStage @IdStage = 2;