require('dotenv').config();

// Connection: DATABASE_URL (team convention in the root .env.example),
// or the separate DB_* variables as a fallback.
const db = process.env.DATABASE_URL
  ? { connectionString: process.env.DATABASE_URL }
  : {
      host: process.env.DB_HOST || 'localhost',
      port: process.env.DB_PORT || 5432,
      database: process.env.DB_NAME || 'foodwatch',
      user: process.env.DB_USER || 'postgres',
      password: process.env.DB_PASSWORD,
    };

module.exports = {
  port: process.env.PORT || 5000,
  corsOrigin: process.env.CORS_ORIGIN || 'http://localhost:5173',
  db,
};
