-- Run as a MySQL administrator using Workbench on a development server.
CREATE DATABASE IF NOT EXISTS libra CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
-- Set the exact same strong value in LIBRA_DB_PASSWORD before starting the API.
-- Replace REPLACE_WITH_A_LOCAL_PASSWORD, then uncomment both lines:
-- CREATE USER IF NOT EXISTS 'libra_app'@'localhost' IDENTIFIED BY 'REPLACE_WITH_A_LOCAL_PASSWORD';
-- GRANT SELECT, INSERT, UPDATE, DELETE, CREATE, ALTER, INDEX, REFERENCES ON libra.* TO 'libra_app'@'localhost';
USE libra;
