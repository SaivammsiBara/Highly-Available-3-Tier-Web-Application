
CREATE TABLE IF NOT EXISTS CUSTOMERS (
    CustomerId INT NOT NULL AUTO_INCREMENT,
    Firstname VARCHAR(50) NOT NULL,
    Lastname VARCHAR(50) NOT NULL,
    Email VARCHAR(254) NOT NULL,
    PhoneNo VARCHAR(20) NOT NULL,
    Address VARCHAR(500) NOT NULL,
    PRIMARY KEY (CustomerId)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci;


CREATE TABLE IF NOT EXISTS Products (
    ProductId INT NOT NULL AUTO_INCREMENT,
    ProductName VARCHAR(150) NOT NULL,
    Description TEXT,
    Price DECIMAL(10,2) NOT NULL,
    StockQuantity INT NOT NULL DEFAULT 0,
    Category VARCHAR(50) NOT NULL,
    SKU VARCHAR(50) NOT NULL,
    ImageURL VARCHAR(500) DEFAULT NULL,
    IsActive TINYINT(1) NOT NULL DEFAULT 1,
    CreatedAt DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,

    PRIMARY KEY (ProductId),
    UNIQUE KEY SKU (SKU),

    CONSTRAINT Products_chk_1 CHECK (Price >= 0),
    CONSTRAINT Products_chk_2 CHECK (StockQuantity >= 0)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci;


CREATE TABLE IF NOT EXISTS Orders (
    OrderId INT NOT NULL AUTO_INCREMENT,
    CustomerId INT NOT NULL,
    OrderDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    TotalAmount DECIMAL(10,2) NOT NULL,
    OrderStatus VARCHAR(50) NOT NULL DEFAULT 'Pending',
    ShippingAddress VARCHAR(255) NOT NULL,

    PRIMARY KEY (OrderId),
    KEY fk_orders_customers (CustomerId),

    CONSTRAINT fk_orders_customers
        FOREIGN KEY (CustomerId)
        REFERENCES CUSTOMERS (CustomerId)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci;


CREATE TABLE IF NOT EXISTS OrderItems (
    OrderItemId INT NOT NULL AUTO_INCREMENT,
    OrderId INT NOT NULL,
    ProductId INT NOT NULL,
    ProductName VARCHAR(255) NOT NULL,
    Quantity INT NOT NULL,
    UnitPrice DECIMAL(10,2) NOT NULL,

    PRIMARY KEY (OrderItemId),
    KEY fk_orderitems_orders (OrderId),
    KEY fk_orderitems_products (ProductId),

    CONSTRAINT fk_orderitems_orders
        FOREIGN KEY (OrderId)
        REFERENCES Orders (OrderId),

    CONSTRAINT fk_orderitems_products
        FOREIGN KEY (ProductId)
        REFERENCES Products (ProductId),

    CONSTRAINT OrderItems_chk_1 CHECK (Quantity > 0),
    CONSTRAINT OrderItems_chk_2 CHECK (UnitPrice >= 0)
) ENGINE=InnoDB
  DEFAULT CHARSET=utf8mb4
  COLLATE=utf8mb4_0900_ai_ci;
