
require('dotenv').config();

const fs = require('fs');
const path = require('path');
const db = require('../db');

const migrationsDir = path.join(__dirname, '..', 'migrations');

async function runMigrations() {
    let connection;

    try {
        connection = await db.getConnection();

        // Create a table to track completed migrations.
        await connection.query(`
            CREATE TABLE IF NOT EXISTS schema_migrations (
                id INT AUTO_INCREMENT PRIMARY KEY,
                migration_name VARCHAR(255) NOT NULL UNIQUE,
                executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        `);

        // Retrieve previously executed migrations.
        const [completed] = await connection.query(
            'SELECT migration_name FROM schema_migrations'
        );

        const completedMigrations = new Set(
            completed.map(row => row.migration_name)
        );

        // Find SQL migration files and execute them in order.
        const migrationFiles = fs.readdirSync(migrationsDir)
            .filter(file => file.endsWith('.sql'))
            .sort();

        for (const file of migrationFiles) {
            if (completedMigrations.has(file)) {
                console.log(`Skipping already executed migration: ${file}`);
                continue;
            }

            console.log(`Running migration: ${file}`);

            const sql = fs.readFileSync(
                path.join(migrationsDir, file),
                'utf8'
            );

            // Execute statements individually.
            // Suitable for the current migration files.
            const statements = sql
                .split(';')
                .map(statement => statement.trim())
                .filter(statement => statement.length > 0);

            for (const statement of statements) {
                await connection.query(statement);
            }

            // Record successful migration execution.
            await connection.execute(
                'INSERT INTO schema_migrations (migration_name) VALUES (?)',
                [file]
            );

            console.log(`Completed migration: ${file}`);
        }

        console.log('All database migrations completed successfully.');

    } catch (error) {
        console.error('Migration failed:', error);
        process.exitCode = 1;

    } finally {
        if (connection) {
            connection.release();
        }

        await db.endPool();
    }
}

runMigrations();
