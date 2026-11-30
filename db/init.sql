-- Database initialisation (runs once when the container is created)
-- Passwords are stored as bcrypt hashes, never in clear text.
CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE users (
    id            SERIAL PRIMARY KEY,
    username      TEXT UNIQUE NOT NULL,
    password_hash TEXT NOT NULL,
    role          TEXT NOT NULL DEFAULT 'user'
);

-- Demo accounts:  admin / Admin@2026   and   alice / alice123
INSERT INTO users (username, password_hash, role) VALUES
    ('admin', crypt('Admin@2026', gen_salt('bf')), 'admin'),
    ('alice', crypt('alice123',   gen_salt('bf')), 'user');
