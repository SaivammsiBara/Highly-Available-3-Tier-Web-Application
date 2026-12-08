
const mysql = require('mysql2/promise');
const {
    SSMClient,
    GetParameterCommand
} = require('@aws-sdk/client-ssm');

let poolPromise;

async function createDatabasePool() {
    let password = process.env.DB_PASSWORD;

    // On AWS EC2, retrieve the password from Parameter Store.
    // Locally, use DB_PASSWORD from the Ubuntu .env file.
    if (!password) {
        console.log('Retrieving database password from Parameter Store...');

        const ssm = new SSMClient({
            region: process.env.AWS_REGION || 'ap-southeast-1'
        });

        const response = await ssm.send(
            new GetParameterCommand({
                Name: '/baraluxe/dev/DB_PASSWORD',
                WithDecryption: true
            })
        );

        password = response.Parameter?.Value;

        if (!password) {
            throw new Error(
                'Database password was not returned by Parameter Store.'
            );
        }

        console.log('Database password retrieved successfully.');
    }

    const requiredVariables = [
        'DB_HOST',
        'DB_USER',
        'DB_NAME'
    ];

    for (const variable of requiredVariables) {
        if (!process.env[variable]) {
            throw new Error(`Missing required environment variable: ${variable}`);
        }
    }

    return mysql.createPool({
        host: process.env.DB_HOST,
        user: process.env.DB_USER,
        password,
        database: process.env.DB_NAME,
        port: Number(process.env.DB_PORT || 3306),
        waitForConnections: true,
        connectionLimit: 10,
        queueLimit: 0
    });
}

async function getPool() {
    if (!poolPromise) {
        poolPromise = createDatabasePool().catch(error => {
            poolPromise = null;
            throw error;
        });
    }

    return poolPromise;
}

// Preserve the existing getConnection() interface used by server.js.
module.exports = {
    getConnection: async () => {
        const pool = await getPool();
        return pool.getConnection();
    },

    endPool: async () => {
        if (poolPromise) {
            const pool = await poolPromise;
            poolPromise = null;
            await pool.end();
        }
    }
};
