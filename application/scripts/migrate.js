
require('dotenv').config();

const fs = require('fs');
const path = require('path');
const db = require('../db');

const migrationsDir = path.join(__dirname, '..', 'migrations');

const MAX_CONNECTION_ATTEMPTS = 30;
const RETRY_DELAY_MS = 10_000;

const LOCK_NAME = 'baraluxe_schema_migration';
const LOCK_WAIT_SECONDS = 600;

const sleep = ms => new Promise(resolve => setTimeout(resolve, ms));

async function getReadyConnection() {
    const permanentErrors = [
        'ER_ACCESS_DENIED_ERROR',
        'ER_ACCESS_DENIED_NO_PASSWORD_ERROR',
        'ER_BAD_DB_ERROR',
        'ER_DBACCESS_DENIED_ERROR',
        'ER_NOT_SUPPORTED_AUTH_MODE'
    ];

    for (let attempt = 1; attempt <= MAX_CONNECTION_ATTEMPTS; attempt++) {
        let connection;

        try {
            console.log(
                `Checking database connection (attempt ${attempt}/${MAX_CONNECTION_ATTEMPTS})...`
            );

            connection = await db.getConnection();

            // Confirm that RDS is accepting queries.
            await connection.query('SELECT 1');

            console.log('Database connection successful.');

            return connection;

        } catch (error) {
            if (connection) {
                try {
                    connection.destroy();
                } catch (destroyError) {
                    console.error('Connection cleanup error:', destroyError.message);
                }
            }

            console.error('Database connection failed:', error.message);

            if (permanentErrors.includes(error.code)) {
                throw error;
            }

            if (attempt === MAX_CONNECTION_ATTEMPTS) {
                throw new Error(
                    `Database unavailable after ${MAX_CONNECTION_ATTEMPTS} attempts.`
                );
            }

            console.log(`Retrying in ${RETRY_DELAY_MS / 1000} seconds...`);

            await sleep(RETRY_DELAY_MS);
        }
    }

    throw new Error('Unable to establish database connection.');
}

async function runMigrations() {
    let connection;
    let lockAcquired = false;
    let migrationFailed = false;

    try {
        // Wait until RDS is reachable.
        connection = await getReadyConnection();

        // Prevent multiple EC2 instances from running migrations together.
        console.log('Acquiring database migration lock...');

        const [lockRows] = await connection.query(
            'SELECT GET_LOCK(?, ?) AS lock_acquired',
            [LOCK_NAME, LOCK_WAIT_SECONDS]
        );

        if (Number(lockRows[0].lock_acquired) !== 1) {
            throw new Error('Could not acquire database migration lock.');
        }

        lockAcquired = true;

        console.log('Migration lock acquired.');

        // Create migration history table.
        await connection.query(`
            CREATE TABLE IF NOT EXISTS schema_migrations (
                id INT AUTO_INCREMENT PRIMARY KEY,
                migration_name VARCHAR(255) NOT NULL UNIQUE,
                executed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        `);

        // Check migration history AFTER acquiring the lock.
        const [completed] = await connection.query(
            'SELECT migration_name FROM schema_migrations'
        );

        const completedMigrations = new Set(
            completed.map(row => row.migration_name)
        );

        // Read and sort SQL migration files.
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

            // Suitable for the current simple SQL migration files.
            const statements = sql
                .split(';')
                .map(statement => statement.trim())
                .filter(statement => statement.length > 0);

            for (const statement of statements) {
                await connection.query(statement);
            }

            // Record only after all statements have succeeded.
            await connection.execute(
                'INSERT INTO schema_migrations (migration_name) VALUES (?)',
                [file]
            );

            console.log(`Completed migration: ${file}`);
        }

        console.log('All database migrations completed successfully.');

    } catch (error) {
        migrationFailed = true;
        console.error('Migration failed:', error);

    } finally {
        // Release the advisory lock before returning the connection.
        if (connection && lockAcquired) {
            try {
                const [rows] = await connection.query(
                    'SELECT RELEASE_LOCK(?) AS lock_released',
                    [LOCK_NAME]
                );

                if (Number(rows[0].lock_released) !== 1) {
                    console.error('Warning: Migration lock was not confirmed released.');
                } else {
                    console.log('Migration lock released.');
                }
            } catch (error) {
                console.error('Failed to release migration lock:', error.message);
                migrationFailed = true;
            }
        }

        if (connection) {
            try {
                connection.release();
            } catch (error) {
                console.error('Connection release failed:', error.message);
                migrationFailed = true;
            }
        }

        try {
            await db.endPool();
        } catch (error) {
            console.error('Database pool shutdown failed:', error.message);
            migrationFailed = true;
        }
    }

    if (migrationFailed) {
        process.exitCode = 1;
    }
}

runMigrations().catch(error => {
    console.error('Unexpected migration error:', error);
    process.exitCode = 1;
});
