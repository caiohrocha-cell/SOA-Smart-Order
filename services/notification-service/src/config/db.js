const { Pool } = require("pg");

const schema = process.env.DB_SCHEMA || "notifications";
const sslMode = (process.env.DB_SSLMODE || "prefer").toLowerCase();
const useSsl = ["require", "verify-ca", "verify-full"].includes(sslMode);

const pool = new Pool({
    host: process.env.DB_HOST || "localhost",
    port: Number(process.env.DB_PORT || 5432),
    database: process.env.DB_NAME || "smartorder",
    user: process.env.DB_USER || "postgres",
    password: process.env.DB_PASSWORD || "postgres",
    max: Number(process.env.DB_POOL_MAX || 4),
    idleTimeoutMillis: 30000,
    connectionTimeoutMillis: 10000,
    ssl: useSsl ? { rejectUnauthorized: false } : false,
    options: `-c search_path=${schema},public`,
});

pool.on("error", (err) => {
    console.error("Erro inesperado no pool PostgreSQL (notification-service):", err.message);
});

async function checkHealth() {
    await pool.query("SELECT 1");
}

module.exports = {
    pool,
    checkHealth,
};
