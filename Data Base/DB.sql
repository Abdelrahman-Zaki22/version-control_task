/*
  Sample MS SQL Server database script for a simple sample app.
  - Creates database `SampleApp`
  - Creates schema `app` and tables: Users, Roles, UserRoles, Categories, Products, Orders, OrderItems
  - Adds a product catalog view and two stored procedures
  - Inserts basic seed data (roles, admin user, sample categories/products)

  To run:
  1. Open SQL Server Management Studio (SSMS) or sqlcmd.
  2. Execute this script on a server where you have permissions to CREATE DATABASE.
  3. Adjust sample passwords and secrets before production use.
*/

-- Drop database if it exists (CAUTION: removes existing data)
IF DB_ID(N'SampleApp') IS NOT NULL
BEGIN
	ALTER DATABASE [SampleApp] SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
	DROP DATABASE [SampleApp];
END
GO

-- Create the SampleApp database
CREATE DATABASE [SampleApp];
GO

USE [SampleApp];
GO

-- Create schema
IF NOT EXISTS (SELECT 1 FROM sys.schemas s WHERE s.name = N'app')
	EXEC('CREATE SCHEMA [app]');
GO

-- Users table
CREATE TABLE app.Users (
	UserId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
	Username NVARCHAR(100) NOT NULL UNIQUE,
	Email NVARCHAR(320) NOT NULL UNIQUE,
	PasswordHash NVARCHAR(512) NULL,
	FullName NVARCHAR(200) NULL,
	IsActive BIT NOT NULL CONSTRAINT DF_Users_IsActive DEFAULT(1),
	CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT SYSUTCDATETIME()
);
GO

-- Roles table
CREATE TABLE app.Roles (
	RoleId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
	RoleName NVARCHAR(100) NOT NULL UNIQUE,
	Description NVARCHAR(400) NULL
);
GO

-- UserRoles (many-to-many)
CREATE TABLE app.UserRoles (
	UserId INT NOT NULL,
	RoleId INT NOT NULL,
	AssignedAt DATETIME2 NOT NULL CONSTRAINT DF_UserRoles_AssignedAt DEFAULT SYSUTCDATETIME(),
	CONSTRAINT PK_UserRoles PRIMARY KEY (UserId, RoleId),
	CONSTRAINT FK_UserRoles_User FOREIGN KEY (UserId) REFERENCES app.Users(UserId) ON DELETE CASCADE,
	CONSTRAINT FK_UserRoles_Role FOREIGN KEY (RoleId) REFERENCES app.Roles(RoleId) ON DELETE CASCADE
);
GO

-- Categories table
CREATE TABLE app.Categories (
	CategoryId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
	Name NVARCHAR(150) NOT NULL UNIQUE,
	Description NVARCHAR(500) NULL
);
GO

-- Products table
CREATE TABLE app.Products (
	ProductId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
	CategoryId INT NULL,
	Name NVARCHAR(200) NOT NULL,
	Description NVARCHAR(MAX) NULL,
	Price DECIMAL(18,2) NOT NULL CONSTRAINT DF_Products_Price DEFAULT(0.00),
	Stock INT NOT NULL CONSTRAINT DF_Products_Stock DEFAULT(0),
	IsActive BIT NOT NULL CONSTRAINT DF_Products_IsActive DEFAULT(1),
	CreatedAt DATETIME2 NOT NULL CONSTRAINT DF_Products_CreatedAt DEFAULT SYSUTCDATETIME(),
	CONSTRAINT FK_Products_Category FOREIGN KEY (CategoryId) REFERENCES app.Categories(CategoryId) ON DELETE SET NULL
);
GO

-- Orders table
CREATE TABLE app.Orders (
	OrderId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
	UserId INT NOT NULL,
	OrderDate DATETIME2 NOT NULL CONSTRAINT DF_Orders_OrderDate DEFAULT SYSUTCDATETIME(),
	Status NVARCHAR(50) NOT NULL CONSTRAINT DF_Orders_Status DEFAULT('New'),
	ShippingAddress NVARCHAR(1000) NULL,
	CONSTRAINT FK_Orders_User FOREIGN KEY (UserId) REFERENCES app.Users(UserId) ON DELETE NO ACTION
);
GO

-- OrderItems table
CREATE TABLE app.OrderItems (
	OrderItemId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
	OrderId INT NOT NULL,
	ProductId INT NOT NULL,
	Quantity INT NOT NULL CONSTRAINT DF_OrderItems_Quantity DEFAULT(1),
	UnitPrice DECIMAL(18,2) NOT NULL,
	LineTotal AS (Quantity * UnitPrice) PERSISTED,
	CONSTRAINT FK_OrderItems_Order FOREIGN KEY (OrderId) REFERENCES app.Orders(OrderId) ON DELETE CASCADE,
	CONSTRAINT FK_OrderItems_Product FOREIGN KEY (ProductId) REFERENCES app.Products(ProductId) ON DELETE NO ACTION
);
GO

-- Useful indexes
CREATE INDEX IX_Products_CategoryId ON app.Products(CategoryId);
CREATE INDEX IX_Users_Email ON app.Users(Email);
GO

-- View: product catalog (simple)
IF OBJECT_ID('app.vw_ProductCatalog', 'V') IS NOT NULL
	DROP VIEW app.vw_ProductCatalog;
GO
CREATE VIEW app.vw_ProductCatalog
AS
SELECT
	p.ProductId,
	p.Name AS ProductName,
	p.Description,
	p.Price,
	p.Stock,
	p.IsActive,
	c.CategoryId,
	c.Name AS CategoryName
FROM app.Products p
LEFT JOIN app.Categories c ON p.CategoryId = c.CategoryId;
GO

-- Stored procedure: Get user orders
IF OBJECT_ID('app.usp_GetUserOrders', 'P') IS NOT NULL
	DROP PROCEDURE app.usp_GetUserOrders;
GO
CREATE PROCEDURE app.usp_GetUserOrders
	@UserId INT
AS
BEGIN
	SET NOCOUNT ON;
	SELECT o.OrderId, o.OrderDate, o.Status, oi.OrderItemId, oi.ProductId, oi.Quantity, oi.UnitPrice, oi.LineTotal
	FROM app.Orders o
	INNER JOIN app.OrderItems oi ON o.OrderId = oi.OrderId
	WHERE o.UserId = @UserId
	ORDER BY o.OrderDate DESC;
END
GO

-- Stored procedure: Add product (simple example)
IF OBJECT_ID('app.usp_AddProduct', 'P') IS NOT NULL
	DROP PROCEDURE app.usp_AddProduct;
GO
CREATE PROCEDURE app.usp_AddProduct
	@CategoryId INT = NULL,
	@Name NVARCHAR(200),
	@Description NVARCHAR(MAX) = NULL,
	@Price DECIMAL(18,2) = 0.00,
	@Stock INT = 0
AS
BEGIN
	SET NOCOUNT ON;
	INSERT INTO app.Products (CategoryId, Name, Description, Price, Stock)
	VALUES (@CategoryId, @Name, @Description, @Price, @Stock);
	SELECT SCOPE_IDENTITY() AS NewProductId;
END
GO

-- Seed some initial data: roles, admin user, categories, products
BEGIN TRANSACTION;
BEGIN TRY

	INSERT INTO app.Roles (RoleName, Description) VALUES (N'Admin', N'Administrator role with full privileges');
	INSERT INTO app.Roles (RoleName, Description) VALUES (N'User', N'Standard application user');

	-- NOTE: replace the PasswordHash with a real hash in production.
	INSERT INTO app.Users (Username, Email, PasswordHash, FullName)
	VALUES (N'admin', N'admin@example.com', N'<REPLACE_WITH_HASH>', N'Administrator');

	DECLARE @AdminUserId INT = SCOPE_IDENTITY();

	-- assign admin role
	DECLARE @AdminRoleId INT = (SELECT RoleId FROM app.Roles WHERE RoleName = N'Admin');
	INSERT INTO app.UserRoles (UserId, RoleId) VALUES (@AdminUserId, @AdminRoleId);

	-- Seed categories
	INSERT INTO app.Categories (Name, Description) VALUES (N'Electronics', N'Gadgets and devices');
	INSERT INTO app.Categories (Name, Description) VALUES (N'Books', N'Printed and electronic books');

	DECLARE @ElectronicsId INT = (SELECT CategoryId FROM app.Categories WHERE Name = N'Electronics');
	DECLARE @BooksId INT = (SELECT CategoryId FROM app.Categories WHERE Name = N'Books');

	-- Seed products
	INSERT INTO app.Products (CategoryId, Name, Description, Price, Stock)
	VALUES (@ElectronicsId, N'Sample Phone', N'A sample smartphone', 399.99, 25);

	INSERT INTO app.Products (CategoryId, Name, Description, Price, Stock)
	VALUES (@BooksId, N'Sample Book', N'A sample book title', 19.99, 100);

	COMMIT TRANSACTION;
END TRY
BEGIN CATCH
	ROLLBACK TRANSACTION;
	DECLARE @ErrMsg NVARCHAR(4000) = ERROR_MESSAGE();
	RAISERROR('Seeding failed: %s', 16, 1, @ErrMsg);
END CATCH
GO

-- Helpful note: change the placeholder password hash above before using the admin account.
-- You can run the view and procedures as follows (examples):
-- SELECT * FROM app.vw_ProductCatalog;
-- EXEC app.usp_GetUserOrders @UserId = 1;
-- EXEC app.usp_AddProduct @CategoryId = 1, @Name = N'New Product', @Price = 9.99, @Stock = 50;

PRINT 'SampleApp database script completed. Run SELECT DB_NAME() to confirm context.';

