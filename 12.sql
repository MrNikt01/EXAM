-- Билет 12: Сеть ресторанов (меню, блюда, ингредиенты, рецепты)

CREATE TABLE Restaurant (
    IdRestaurant INT PRIMARY KEY IDENTITY(1,1),
    Name NVARCHAR(100) NOT NULL,
    Address NVARCHAR(200) NOT NULL
);

CREATE TABLE Dish (
    IdDish INT PRIMARY KEY IDENTITY(1,1),
    NameDish NVARCHAR(100) UNIQUE NOT NULL,
    Price DECIMAL(10,2) NOT NULL,
    IdRestaurant INT NOT NULL FOREIGN KEY REFERENCES Restaurant(IdRestaurant)
);

CREATE TABLE Ingredient (
    IdIngredient INT PRIMARY KEY IDENTITY(1,1),
    IngredientName NVARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE Recipe (
    IdRecipe INT PRIMARY KEY IDENTITY(1,1),
    IdDish INT NOT NULL FOREIGN KEY REFERENCES Dish(IdDish),
    IdIngredient INT NOT NULL FOREIGN KEY REFERENCES Ingredient(IdIngredient),
    Quantity DECIMAL(10,2) NOT NULL  -- количество в граммах/мл
);

INSERT INTO Restaurant (Name, Address) VALUES
('Итальянский дворик', 'Москва, ул. Тверская, 10'),
('Суши-бар Сакура', 'Москва, Ленинский пр-т, 25');

INSERT INTO Dish (NameDish, Price, IdRestaurant) VALUES
('Пицца Маргарита', 550, 1),
('Паста Карбонара', 450, 1),
('Ролл Филадельфия', 600, 2);

INSERT INTO Ingredient (IngredientName) VALUES
('томат'), ('сыр моцарелла'), ('базилик'), ('сливки'), ('пармезан'), ('лосось'), ('огурец'), ('рис');

INSERT INTO Recipe (IdDish, IdIngredient, Quantity) VALUES
(1, 1, 100), (1, 2, 150), (1, 3, 10),
(2, 4, 80), (2, 5, 50), (2, 1, 30),
(3, 6, 100), (3, 7, 50), (3, 8, 200);

-- Подзапрос: блюда, содержащие определённый ингредиент (например, 'томат')
DECLARE @IngredientName NVARCHAR(100) = 'томат';
SELECT d.NameDish
FROM Dish d
WHERE d.IdDish IN (
    SELECT r.IdDish
    FROM Recipe r
    JOIN Ingredient i ON r.IdIngredient = i.IdIngredient
    WHERE i.IngredientName = @IngredientName
);

-- Триггер для Recipe (история изменений рецептов)
CREATE TABLE RecipeHistory (
    HistoryId INT IDENTITY PRIMARY KEY,
    RecipeId INT,
    IdDish INT,
    IdIngredient INT,
    Quantity DECIMAL(10,2),
    ChangeType VARCHAR(10),
    ChangeDateTime DATETIME DEFAULT GETDATE()
);
GO

CREATE TRIGGER trg_Recipe_Audit
ON Recipe
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO RecipeHistory (RecipeId, IdDish, IdIngredient, Quantity, ChangeType)
    SELECT i.IdRecipe, i.IdDish, i.IdIngredient, i.Quantity, 'INSERT'
    FROM inserted i WHERE NOT EXISTS (SELECT 1 FROM deleted d WHERE d.IdRecipe = i.IdRecipe);
    
    INSERT INTO RecipeHistory (RecipeId, IdDish, IdIngredient, Quantity, ChangeType)
    SELECT d.IdRecipe, d.IdDish, d.IdIngredient, d.Quantity, 'DELETE'
    FROM deleted d WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.IdRecipe = d.IdRecipe);
    
    INSERT INTO RecipeHistory (RecipeId, IdDish, IdIngredient, Quantity, ChangeType)
    SELECT d.IdRecipe, d.IdDish, d.IdIngredient, d.Quantity, 'UPDATE_OLD'
    FROM deleted d INNER JOIN inserted i ON d.IdRecipe = i.IdRecipe;
    
    INSERT INTO RecipeHistory (RecipeId, IdDish, IdIngredient, Quantity, ChangeType)
    SELECT i.IdRecipe, i.IdDish, i.IdIngredient, i.Quantity, 'UPDATE_NEW'
    FROM inserted i INNER JOIN deleted d ON i.IdRecipe = d.IdRecipe;
END;
GO

-- Процедура: возвращает рецепт блюда (ингредиенты и их количество)
CREATE PROCEDURE GetDishRecipe
    @IdDish INT
AS
BEGIN
    SELECT i.IngredientName, r.Quantity
    FROM Recipe r
    JOIN Ingredient i ON r.IdIngredient = i.IdIngredient
    WHERE r.IdDish = @IdDish;
END;
GO

EXEC GetDishRecipe @IdDish = 1;