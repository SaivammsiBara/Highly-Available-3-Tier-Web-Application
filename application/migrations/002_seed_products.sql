
INSERT IGNORE INTO Products
    (ProductId, ProductName, Description, Price,
     StockQuantity, Category, SKU, ImageURL, IsActive)
VALUES
    (
        1,
        'Airpods Pro 3',
        'Studio-grade active noise cancellation, 40-hour battery and plush memory-foam cushions for all-day listening.',
        249.00, 0, 'Electronics', 'BAR-001',
        'https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/airpods-pro-3-hero-select-202509_FMT_WHH.jpg',
        1
    ),
    (
        2,
        'Apple Watch SE 3',
        'Always-on AMOLED display, GPS, heart-rate and sleep tracking, with a 7-day battery in a lightweight aluminium case.',
        299.00, 0, 'Electronics', 'BAR-002',
        'https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/iphone+smart+watch.webp',
        1
    ),
    (
        3,
        'New Balance Shoes',
        'Responsive foam cushioning and a breathable knit upper built for daily miles and weekend adventures.',
        200.00, 0, 'Footwear', 'BAR-003',
        'https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/new-balance-574-black-1-2_3-6a8593c790c4e.webp',
        1
    ),
    (
        4,
        'Adidas Samba',
        'A clean, versatile everyday sneaker in premium leather with a durable cupsole.',
        263.00, 0, 'Footwear', 'BAR-004',
        'https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/adidas+shoe+images.jpg',
        1
    ),
    (
        5,
        'Nike Shoes',
        'Aggressive grip, a protective toe cap and waterproof mesh for confident off-road performance.',
        159.00, 0, 'Footwear', 'BAR-005',
        'https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/ad22b92Nike-HJ1102-115_1.avif',
        1
    ),
    (
        6,
        'Adidas White T-shirt',
        'Heavyweight 100% organic cotton with a relaxed, structured fit that gets better with every wear.',
        55.00, 0, 'Fashion', 'BAR-006',
        'https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/adidas+tshirt.jpg',
        1
    ),
    (
        7,
        'Brown Leather Jacket',
        'Lightweight, windproof and water-resistant shell with taped seams and packable design.',
        179.00, 0, 'Fashion', 'BAR-007',
        'https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/Leather+Jacket+men%27s.jpg',
        1
    ),
    (
        8,
        'Safari Backpack',
        'Full-grain mesh with a padded 16-inch laptop sleeve and smart organization for work and travel.',
        65.00, 0, 'Accessories', 'BAR-008',
        'https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/backpack+image.jpg',
        1
    ),
    (
        9,
        'Ray-Ban Meta Gen 1 Sunglasses',
        'Polarized lenses with 100% UV protection, AI Glasses for Men.',
        299.00, 0, 'Accessories', 'BAR-009',
        'https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/rayban+smart+glasses.jpg',
        1
    );
