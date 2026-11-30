"""
Backend API  -  VERSION 1 (INSECURE ON PURPOSE)

This is the "before" code used in the demo. It contains 3 classic bugs
that the Jenkins pipeline will catch:

  [VULN 1] Hardcoded database password      -> caught by Gitleaks (secret scan)
  [VULN 2] SQL injection in the login query -> caught by Bandit + Semgrep (SAST)
  [VULN 3] Flask debug mode on all interfaces -> caught by Bandit (SAST)

The fixed version lives in demo/fix/backend/app.py and is applied with
scripts/apply-fix.ps1
"""
import os

import psycopg2
from flask import Flask, jsonify, request

app = Flask(__name__)

# [VULN 1] Secret written directly in the source code (ends up in git history!)
DB_PASSWORD = "SuperSecret123!"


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
    username = data.get("username", "")
    password = data.get("password", "")

    conn = get_db()
    cur = conn.cursor()
    # [VULN 2] User input is pasted straight into SQL -> SQL injection.
    # Try username:  admin' --   (any password) and you are logged in as admin.
    cur.execute(
        f"SELECT username, role FROM users "
        f"WHERE username = '{username}' AND password_hash = crypt('{password}', password_hash)"
    )
    row = cur.fetchone()
    conn.close()

    if row:
        return jsonify(ok=True, message=f"Welcome {row[0]}!", role=row[1])
    return jsonify(ok=False, message="Invalid username or password"), 401


if __name__ == "__main__":
    # [VULN 3] Debug mode exposes an interactive console = remote code execution.
    app.run(host="0.0.0.0", port=5000, debug=True)
