# Gambit - Knight's Path Chess Club
# hikaru@hikaruconsulting.dev
import os
import sqlite3
import datetime
from functools import wraps

import jwt
from flask import (
    Flask, render_template, render_template_string,
    request, redirect, url_for, jsonify, make_response, abort
)

APP_DIR = os.path.dirname(os.path.abspath(__file__))
DB_PATH = os.path.join(APP_DIR, "db", "gambit.db")

# TODO move this to env var before launch -h
JWT_SECRET = "gambit"
JWT_ALG = "HS256"

app = Flask(__name__)


def db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def make_token(user):
    payload = {
        "sub": user["username"],
        "role": user["role"],
        "iat": datetime.datetime.utcnow(),
        "exp": datetime.datetime.utcnow() + datetime.timedelta(hours=12),
    }
    return jwt.encode(payload, JWT_SECRET, algorithm=JWT_ALG)


def current_user():
    token = request.cookies.get("session")
    if not token:
        token = request.headers.get("Authorization", "").replace("Bearer ", "")
    if not token:
        return None
    try:
        payload = jwt.decode(token, JWT_SECRET, algorithms=[JWT_ALG])
        return payload
    except jwt.PyJWTError:
        return None


def login_required(f):
    @wraps(f)
    def wrapper(*a, **kw):
        u = current_user()
        if not u:
            return redirect(url_for("login"))
        return f(u, *a, **kw)
    return wrapper


def admin_required(f):
    @wraps(f)
    def wrapper(*a, **kw):
        u = current_user()
        if not u or u.get("role") != "admin":
            abort(403)
        return f(u, *a, **kw)
    return wrapper


@app.route("/")
def index():
    return render_template("index.html", user=current_user())


@app.route("/about")
def about():
    return render_template("about.html", user=current_user())


@app.route("/register", methods=["GET", "POST"])
def register():
    if request.method == "POST":
        username = request.form.get("username", "").strip()
        password = request.form.get("password", "")
        if not username or not password:
            return render_template("register.html", error="Missing fields")
        try:
            with db() as c:
                c.execute(
                    "INSERT INTO users (username, password, role, rating) VALUES (?, ?, 'player', 1200)",
                    (username, password),
                )
        except sqlite3.IntegrityError:
            return render_template("register.html", error="Username taken")
        return redirect(url_for("login"))
    return render_template("register.html")


@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        username = request.form.get("username", "")
        password = request.form.get("password", "")
        with db() as c:
            row = c.execute(
                "SELECT * FROM users WHERE username = ? AND password = ?",
                (username, password),
            ).fetchone()
        if not row:
            return render_template("login.html", error="Invalid credentials")
        token = make_token(row)
        resp = make_response(redirect(url_for("dashboard")))
        resp.set_cookie("session", token, httponly=False)
        return resp
    return render_template("login.html")


@app.route("/logout")
def logout():
    resp = make_response(redirect(url_for("index")))
    resp.delete_cookie("session")
    return resp


@app.route("/dashboard")
@login_required
def dashboard(user):
    with db() as c:
        row = c.execute(
            "SELECT username, role, rating FROM users WHERE username = ?",
            (user["sub"],),
        ).fetchone()
    return render_template("dashboard.html", user=user, profile=row)


# Magnus wanted template variables in announcements so admins
# can drop in {{ club_name }} and {{ date }} etc.
@app.route("/admin", methods=["GET", "POST"])
@admin_required
def admin(user):
    rendered = None
    if request.method == "POST":
        template = request.form.get("template", "")
        # render inline so they can preview before sending
        rendered = render_template_string(template, club_name="Knight's Path", date=datetime.date.today())
    return render_template("admin.html", user=user, rendered=rendered)


# json api (for the dashboard js, maybe mobile later)

@app.route("/api/v1/login", methods=["POST"])
def api_login():
    data = request.get_json(silent=True) or {}
    username = data.get("username", "")
    password = data.get("password", "")
    with db() as c:
        row = c.execute(
            "SELECT * FROM users WHERE username = ? AND password = ?",
            (username, password),
        ).fetchone()
    if not row:
        return jsonify({"error": "invalid credentials"}), 401
    return jsonify({"token": make_token(row)})


@app.route("/api/v1/me")
def api_me():
    u = current_user()
    if not u:
        return jsonify({"error": "unauthorized"}), 401
    return jsonify(u)


if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000)
