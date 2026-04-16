-- Шаблон: выборка из таблицы А по условию, полученному из таблицы Б

SELECT 
    поле1, 
    поле2, 
    ...
FROM ОсновнаяТаблица
WHERE столбец_для_сравнения = (      -- или IN, >, <, EXISTS
    SELECT TOP 1 какой_то_столбец
    FROM ВспомогательнаяТаблица
    WHERE условие_фильтрации_в_подзапросе
    GROUP BY столбец_для_группировки
    ORDER BY агрегатная_функция(столбец) DESC   -- или ASC
);

--------------------------------------------------------------------------------------

CREATE TABLE [ИмяТаблицы]_History (
    HistoryId INT IDENTITY PRIMARY KEY,
    -- все столбцы из основной таблицы (те же типы)
    Id INT,                     -- первичный ключ исходной таблицы
    столбец2 ...,
    столбец3 ...,
    -- служебные поля
    ChangeType VARCHAR(10),     -- 'INSERT', 'UPDATE_OLD', 'UPDATE_NEW', 'DELETE'
    ChangeDateTime DATETIME DEFAULT GETDATE(),
    ChangedBy NVARCHAR(100) DEFAULT SUSER_NAME()
);

CREATE TRIGGER trg_[ИмяТаблицы]_Audit
ON [ИмяТаблицы]
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    
    -- INSERT
    INSERT INTO [ИмяТаблицы]_History (Id, столбец2, столбец3, ..., ChangeType)
    SELECT Id, столбец2, столбец3, ..., 'INSERT'
    FROM inserted i
    WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.Id = i.Id);
    
    -- DELETE
    INSERT INTO [ИмяТаблицы]_History (Id, столбец2, столбец3, ..., ChangeType)
    SELECT Id, столбец2, столбец3, ..., 'DELETE'
    FROM deleted d
    WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.Id = d.Id);
    
    -- UPDATE (старые значения)
    INSERT INTO [ИмяТаблицы]_History (Id, столбец2, столбец3, ..., ChangeType)
    SELECT d.Id, d.столбец2, d.столбец3, ..., 'UPDATE_OLD'
    FROM deleted d
    INNER JOIN inserted i ON d.Id = i.Id;
    
    -- UPDATE (новые значения)
    INSERT INTO [ИмяТаблицы]_History (Id, столбец2, столбец3, ..., ChangeType)
    SELECT i.Id, i.столбец2, i.столбец3, ..., 'UPDATE_NEW'
    FROM inserted i
    INNER JOIN deleted d ON i.Id = d.Id;
END;

--------------------------------------------------------------------------------------
CREATE PROCEDURE Get[Что_возвращаем]
    @Параметр1 INT,               -- тип может быть любой
    @Параметр2 INT,
    @Параметр3 INT = 30           -- значение по умолчанию
AS
BEGIN
    SELECT SUM(Нужное_поле) AS ResultName
    FROM Таблица
    WHERE поле1 = @Параметр1
      AND поле2 = @Параметр2
      AND дата_поле >= DATEADD(DAY, -@Параметр3, GETDATE());
END;


--------------------------------------------------------------------------------------

CREATE PROCEDURE Get[Что_возвращаем]
    @Параметр1 INT
AS
BEGIN
    SELECT поле1, поле2, ...
    FROM Таблица
    WHERE условие = @Параметр1
    ORDER BY поле_для_сортировки;
END;