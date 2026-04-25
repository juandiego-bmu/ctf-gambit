# seed the db with initial club members
import os
import sqlite3

DB_DIR = "/var/www/gambit/db"
DB_PATH = os.path.join(DB_DIR, "gambit.db")

os.makedirs(DB_DIR, exist_ok=True)

conn = sqlite3.connect(DB_PATH)
c = conn.cursor()

c.execute("""
CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    username TEXT NOT NULL UNIQUE,
    password TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'player',
    rating INTEGER NOT NULL DEFAULT 1200
)
""")

# yeah these are plaintext, will hash later -h
seed_users = [
    ("magnus",    "Sicil1an_Defen$e_2026", "admin",  2150),
    ("elena",     "X#9kL$mP2vR!qW7nZ&jY",  "player", 1890),
    ("hikaru",    "blitz_king",            "player", 2400),
    ("guest",     "guest",                 "player", 1000),
]

for u in seed_users:
    c.execute(
        "INSERT OR IGNORE INTO users (username, password, role, rating) VALUES (?, ?, ?, ?)",
        u,
    )

conn.commit()
conn.close()
print("Gambit DB initialized.")
