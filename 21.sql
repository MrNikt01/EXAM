-- Билет 21: Экологический мониторинг (датчики, показатели, проекты)

CREATE TABLE EcoProject (
    IdProject INT PRIMARY KEY IDENTITY(1,1),
    ProjectName NVARCHAR(200) NOT NULL,
    StartDate DATE NOT NULL,
    EndDate DATE,
    Status NVARCHAR(50) NOT NULL  -- 'Планирование', 'Активен', 'Завершён'
);

CREATE TABLE Sensor (
    IdSensor INT PRIMARY KEY IDENTITY(1,1),
    SensorCode NVARCHAR(50) UNIQUE NOT NULL,
    Location NVARCHAR(200) NOT NULL,
    ParameterType NVARCHAR(50) NOT NULL,  -- 'Воздух', 'Вода', 'Почва'
    IdProject INT NOT NULL FOREIGN KEY REFERENCES EcoProject(IdProject)
);

CREATE TABLE Measurement (
    IdMeasurement INT PRIMARY KEY IDENTITY(1,1),
    IdSensor INT NOT NULL FOREIGN KEY REFERENCES Sensor(IdSensor),
    MeasurementDateTime DATETIME NOT NULL DEFAULT GETDATE(),
    Value DECIMAL(12,4) NOT NULL,
    Unit NVARCHAR(20) NOT NULL
);

INSERT INTO EcoProject (ProjectName, StartDate, EndDate, Status) VALUES
('Чистый воздух Москвы', '2025-01-01', NULL, 'Активен'),
('Оздоровление рек', '2024-06-01', '2025-03-30', 'Завершён');

INSERT INTO Sensor (SensorCode, Location, ParameterType, IdProject) VALUES
('AQ-001', 'Москва, Тверская застава', 'Воздух', 1),
('AQ-002', 'Москва, Ленинский проспект', 'Воздух', 1),
('WQ-001', 'Река Москва, Рублёво', 'Вода', 2);

INSERT INTO Measurement (IdSensor, MeasurementDateTime, Value, Unit) VALUES
(1, DATEADD(HOUR, -2, GETDATE()), 35.5, 'мкг/м³'),
(1, DATEADD(HOUR, -5, GETDATE()), 42.1, 'мкг/м³'),
(2, DATEADD(HOUR, -1, GETDATE()), 28.3, 'мкг/м³'),
(3, DATEADD(DAY, -1, GETDATE()), 7.2, 'pH');

-- Подзапрос: получить список проектов с фильтрацией по статусу
DECLARE @ProjectStatus NVARCHAR(50) = 'Активен';
SELECT ProjectName, StartDate, EndDate, Status
FROM EcoProject
WHERE Status = @ProjectStatus;

-- Триггер для Measurement (история критических измерений, например, превышение порога)
CREATE TABLE CriticalMeasurement (
    IdCritical INT IDENTITY PRIMARY KEY,
    MeasurementId INT,
    SensorCode NVARCHAR(50),
    Value DECIMAL(12,4),
    Unit NVARCHAR(20),
    MeasurementDateTime DATETIME,
    LoggedAt DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Measurement_Alert
ON Measurement
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    -- Если значение превышает 50 (для воздуха) или pH < 6.5 / > 8.5, логируем
    INSERT INTO CriticalMeasurement (MeasurementId, SensorCode, Value, Unit, MeasurementDateTime)
    SELECT i.IdMeasurement, s.SensorCode, i.Value, i.Unit, i.MeasurementDateTime
    FROM inserted i
    JOIN Sensor s ON i.IdSensor = s.IdSensor
    WHERE (s.ParameterType = 'Воздух' AND i.Value > 50)
       OR (s.ParameterType = 'Вода' AND (i.Value < 6.5 OR i.Value > 8.5));
END;
GO

-- Процедура: создание нового проекта по охране окружающей среды
CREATE PROCEDURE CreateEcoProject
    @ProjectName NVARCHAR(200),
    @StartDate DATE,
    @Status NVARCHAR(50) = 'Планирование'
AS
BEGIN
    INSERT INTO EcoProject (ProjectName, StartDate, Status)
    VALUES (@ProjectName, @StartDate, @Status);
END;
GO

EXEC CreateEcoProject @ProjectName = 'Зелёный город', @StartDate = '2025-05-01';