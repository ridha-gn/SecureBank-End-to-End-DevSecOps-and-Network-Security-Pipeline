"""
Backend API  -  VERSION 2 (FIXED)

What changed compared to version 1:
  [FIX 1] Password comes from an environment variable (stored in Jenkins Credentials),
          never from the source code.
  [FIX 2] Parameterized query: user input is sent as DATA, never as SQL code.
  [FIX 3] No Flask debug server: the container runs Gunicorn (production server).
  [BONUS] Basic input validation + generic error messages.
"""
import os

import psycopg2
from flask import Flask, jsonify, request

app = Flask(__name__)

# [FIX 1] Secret injected at runtime (Jenkins credential -> docker compose -> env var)
DB_PASSWORD = os.environ["DB_PASSWORD"]

MAX_FIELD_LENGTH = 64


def get_db():
    return psycopg2.connect(
        host=os.environ.get("DB_HOST", "db"),
        dbname=os.environ.get("DB_NAME", "appdb"),
        user=os.environ.get("DB_USER", "appuser"),
        password=DB_PASSWORD,
    )


@app.get("/api/health")
def health():
    return jsonify(status="ok")


@app.post("/api/login")
def login():
    data = request.get_json(silent=True) or {}
    username = str(data.get("username", ""))
    password = str(data.get("password", ""))

    # [BONUS] Reject empty / oversized input early
    if not username or not password or len(username) > MAX_FIELD_LENGTH or len(password) > MAX_FIELD_LENGTH:
        return jsonify(ok=False, message="Invalid username or password"), 400

    conn = get_db()
    try:
        with conn.cursor() as cur:
            # [FIX 2] Placeholders (%s): the database driver escapes the values safely.
            cur.execute(
                "SELECT username, role FROM users "
                "WHERE username = %s AND password_hash = crypt(%s, password_hash)",
                (username, password),
            )
            row = cur.fetchone()
    finally:
        conn.close()

    if row:
        return jsonify(ok=True, message=f"Welcome {row[0]}!", role=row[1])
    return jsonify(ok=False, message="Invalid username or password"), 401

# [FIX 3] No app.run(debug=True): Gunicorn starts the app (see backend/Dockerfile).
