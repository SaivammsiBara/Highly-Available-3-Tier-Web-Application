
const express = require('express');
require('dotenv').config();

const db = require('./db');

const app = express();

app.use(express.json({ limit: '100kb' }));

// Homepage
app.get('/', (req, res) => {
    res.sendFile(__dirname + '/index.html');
});

// Baraluxe product catalogue
const products = [
    {
        id: 1,
        n: "Airpods Pro 3",
        c: "Electronics",
        p: 249,
        o: 329,
        r: 4.8,
        rv: 2140,
        pop: 980,
        i: "https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/airpods-pro-3-hero-select-202509_FMT_WHH.jpg",
        d: "Studio-grade active noise cancellation, 40-hour battery and plush memory-foam cushions for all-day listening."
    },
    {
        id: 2,
        n: "Apple Watch SE 3",
        c: "Electronics",
        p: 299,
        o: 349,
        r: 4.6,
        rv: 1530,
        pop: 910,
        i: "https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/iphone+smart+watch.webp",
        d: "Always-on AMOLED display, GPS, heart-rate and sleep tracking, with a 7-day battery in a lightweight aluminium case."
    },
    {
        id: 3,
        n: "New Balance Shoes",
        c: "Footwear",
        p: 200,
        o: 189,
        r: 4.7,
        rv: 1920,
        pop: 950,
        i: "https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/new-balance-574-black-1-2_3-6a8593c790c4e.webp",
        d: "Responsive foam cushioning and a breathable knit upper built for daily miles and weekend adventures."
    },
    {
        id: 4,
        n: "Adidas Samba",
        c: "Footwear",
        p: 263,
        o: null,
        r: 4.4,
        rv: 760,
        pop: 700,
        i: "https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/adidas+shoe+images.jpg",
        d: "A clean, versatile everyday sneaker in premium leather with a durable cupsole."
    },
    {
        id: 5,
        n: "Nike Shoes",
        c: "Footwear",
        p: 159,
        o: 199,
        r: 4.6,
        rv: 540,
        pop: 520,
        i: "https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/ad22b92Nike-HJ1102-115_1.avif",
        d: "Aggressive grip, a protective toe cap and waterproof mesh for confident off-road performance."
    },
    {
        id: 6,
        n: "Adidas White T-shirt",
        c: "Fashion",
        p: 55,
        o: null,
        r: 4.3,
        rv: 3100,
        pop: 830,
        i: "https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/adidas+tshirt.jpg",
        d: "Heavyweight 100% organic cotton with a relaxed, structured fit that gets better with every wear."
    },
    {
        id: 7,
        n: "Brown Leather Jacket",
        c: "Fashion",
        p: 179,
        o: 249,
        r: 4.7,
        rv: 690,
        pop: 610,
        i: "https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/Leather+Jacket+men's.jpg",
        d: "Lightweight, windproof and water-resistant shell with taped seams and packable design."
    },
    {
        id: 8,
        n: "Safari Backpack",
        c: "Accessories",
        p: 65,
        o: null,
        r: 4.8,
        rv: 980,
        pop: 790,
        i: "https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/backpack+image.jpg",
        d: "Full-grain mesh with a padded 16-inch laptop sleeve and smart organization for work and travel."
    },
    {
        id: 9,
        n: "Ray-Ban Meta Gen 1 Sunglasses",
        c: "Accessories",
        p: 299,
        o: 149,
        r: 4.4,
        rv: 1220,
        pop: 560,
        i: "https://saivammsiecommerceproject.s3.ap-south-2.amazonaws.com/rayban+smart+glasses.jpg",
        d: "Polarized lenses with 100% UV protection, AI Glasses for Men."
    }
];

// GET API: return all products
app.get('/api/products', (req, res) => {
    res.json(products);
});

// GET API: return one product by ID
app.get('/api/products/:id', (req, res) => {
    const id = Number(req.params.id);

    const product = products.find(p => p.id === id);

    if (!product) {
        return res.status(404).json({
            message: "Product not found"
        });
    }

    res.json(product);
});

// POST API: create an order in RDS
app.post('/api/orders', async (req, res) => {
    const { customer, items } = req.body || {};

    const MAX_ITEMS = 20;
    const MAX_QUANTITY = 100;
    const MAX_ORDER_TOTAL = 1000000;

    // Validate customer details
    if (
        !customer ||
        typeof customer.name !== 'string' ||
        !customer.name.trim() ||
        customer.name.trim().length > 100 ||
        typeof customer.email !== 'string' ||
        !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(customer.email.trim()) ||
        customer.email.trim().length > 254 ||
        typeof customer.phone !== 'string' ||
        !/^[0-9+\-\s()]{7,20}$/.test(customer.phone.trim()) ||
        typeof customer.address !== 'string' ||
        !customer.address.trim() ||
        customer.address.trim().length > 500 ||
        !Array.isArray(items) ||
        items.length === 0 ||
        items.length > MAX_ITEMS
    ) {
        return res.status(400).json({
            message: 'Invalid customer or order details'
        });
    }

    // Validate order items
    const normalizedItems = [];

    for (const item of items) {
        if (
            !item ||
            !Number.isSafeInteger(Number(item.productId)) ||
            Number(item.productId) <= 0 ||
            !Number.isSafeInteger(Number(item.quantity)) ||
            Number(item.quantity) <= 0 ||
            Number(item.quantity) > MAX_QUANTITY
        ) {
            return res.status(400).json({
                message: 'Invalid product ID or quantity'
            });
        }

        normalizedItems.push({
            productId: Number(item.productId),
            quantity: Number(item.quantity)
        });
    }

    // Merge duplicate product IDs
    const quantityMap = new Map();

    for (const item of normalizedItems) {
        const currentQuantity =
            quantityMap.get(item.productId) || 0;

        const newQuantity = currentQuantity + item.quantity;

        if (newQuantity > MAX_QUANTITY) {
            return res.status(400).json({
                message: 'Maximum quantity per product is 100'
            });
        }

        quantityMap.set(item.productId, newQuantity);
    }

    const orderItemsInput = [...quantityMap.entries()].map(
        ([productId, quantity]) => ({
            productId,
            quantity
        })
    );

    let connection;
    let transactionStarted = false;

    try {
        connection = await db.getConnection();

        await connection.beginTransaction();
        transactionStarted = true;

        // Split customer name
        const nameParts = customer.name.trim().split(/\s+/);
        const firstName = nameParts.shift();
        const lastName = nameParts.join(' ');

        // Save customer details
        const [customerResult] = await connection.execute(
            `INSERT INTO CUSTOMERS
            (Firstname, Lastname, Email, PhoneNo, Address)
            VALUES (?, ?, ?, ?, ?)`,
            [
                firstName,
                lastName,
                customer.email.trim(),
                customer.phone.trim(),
                customer.address.trim()
            ]
        );

        // Retrieve active products and prices from RDS
        const productIds = orderItemsInput.map(
            item => item.productId
        );

        const [dbProducts] = await connection.query(
            `SELECT ProductId, ProductName, Price
             FROM Products
             WHERE ProductId IN (?) AND IsActive = TRUE
             FOR UPDATE`,
            [productIds]
        );

        const productMap = new Map(
            dbProducts.map(product => [
                Number(product.ProductId),
                product
            ])
        );

        let total = 0;

        // Prepare order items using database prices
        const orderItems = orderItemsInput.map(item => {
            const product = productMap.get(item.productId);

            if (!product) {
                const error = new Error(
                    `Product ${item.productId} not found or inactive`
                );

                error.statusCode = 400;
                throw error;
            }

            const price = Number(product.Price);

            if (!Number.isFinite(price) || price < 0) {
                throw new Error(
                    'Invalid product price in database'
                );
            }

            total += price * item.quantity;

            return {
                productId: Number(product.ProductId),
                name: product.ProductName,
                quantity: item.quantity,
                price
            };
        });

        total = Number(total.toFixed(2));

        // Validate final order total
        if (
            !Number.isFinite(total) ||
            total <= 0 ||
            total > MAX_ORDER_TOTAL
        ) {
            const error = new Error(
                'Order total is outside the permitted limit'
            );

            error.statusCode = 400;
            throw error;
        }

        // Save order
        const [orderResult] = await connection.execute(
            `INSERT INTO Orders
            (CustomerId, TotalAmount, ShippingAddress)
            VALUES (?, ?, ?)`,
            [
                customerResult.insertId,
                total,
                customer.address.trim()
            ]
        );

        // Save individual order items
        for (const item of orderItems) {
            await connection.execute(
                `INSERT INTO OrderItems
                (OrderId, ProductId, ProductName, Quantity, UnitPrice)
                VALUES (?, ?, ?, ?, ?)`,
                [
                    orderResult.insertId,
                    item.productId,
                    item.name,
                    item.quantity,
                    item.price
                ]
            );
        }

        // Commit transaction
        await connection.commit();
        transactionStarted = false;

        return res.status(201).json({
            message: 'Order created successfully',
            order: {
                id: orderResult.insertId,
                orderNumber: `BLX-${orderResult.insertId}`,
                total,
                status: 'Pending'
            }
        });

    } catch (error) {
        // Roll back failed transactions
        if (connection && transactionStarted) {
            try {
                await connection.rollback();
                console.log(
                    'Transaction rolled back successfully.'
                );
            } catch (rollbackError) {
                console.error(
                    'Transaction rollback failed:',
                    rollbackError
                );
            }
        }

        console.error('Order error:', error);

        if (!res.headersSent) {
            return res.status(error.statusCode || 500).json({
                message: error.statusCode
                    ? error.message
                    : 'Unable to create order'
            });
        }

    } finally {
        // Always release the database connection
        if (connection) {
            connection.release();
        }
    }
});

// Application liveness check
app.get('/health', (req, res) => {
    res.status(200).json({
        status: 'healthy'
    });
});

// Database readiness check
app.get('/ready', async (req, res) => {
    let connection;

    try {
        connection = await db.getConnection();
        await connection.query('SELECT 1');

        return res.status(200).json({
            status: 'ready',
            database: 'connected'
        });

    } catch (error) {
        console.error('Readiness check failed:', error.message);

        return res.status(503).json({
            status: 'not ready',
            database: 'unavailable'
        });

    } finally {
        if (connection) {
            connection.release();
        }
    }
});

// Start server
const server = app.listen(3001, () => {
    console.log('Baraluxe server running on port 3001');
});

// Graceful shutdown
let shuttingDown = false;

async function gracefulShutdown(signal) {
    if (shuttingDown) return;

    shuttingDown = true;

    console.log(`${signal} received. Starting graceful shutdown...`);

    // Stop accepting new connections and wait for ongoing requests.
    server.close(async (error) => {
        if (error) {
            console.error('HTTP server shutdown error:', error);
            process.exitCode = 1;
        }

        try {
            await db.endPool();
            console.log('Database connection pool closed.');
        } catch (dbError) {
            console.error('Database pool shutdown failed:', dbError);
            process.exitCode = 1;
        }

        console.log('Baraluxe shutdown completed.');
        process.exit();
    });

    // Force shutdown if requests do not finish within 25 seconds.
    setTimeout(() => {
        console.error('Graceful shutdown timed out. Forcing shutdown.');

        server.closeAllConnections();
        process.exit(1);
    }, 25000).unref();
}

process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
process.on('SIGINT', () => gracefulShutdown('SIGINT'));
