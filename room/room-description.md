# Gambit

Difficulty: Medium | Category: Web exploitation, privesc | OS: Linux

Tags: nmap, JWT, SSTI, Jinja2, Flask, SUID, command injection, privilege escalation

> Sequel to **Checkmate**. Completing it first isn't required but it adds context.

---

## Room description

After last year's breach, Magnus hired a contractor (*Hikaru Consulting*) to rebuild the Knight's Path Chess Club platform. New stack, JWT auth, the works. Hikaru keeps calling it "industry-grade". Magnus is convinced.

You're about to prove him wrong.

Prerequisites: basic Linux, nmap, web fundamentals, a JWT cracking tool (`jwt_tool`, `john`, or `hashcat`), and some familiarity with Jinja2 SSTI.

---

## Task 1 - Opening preparation (recon)

Deploy the machine and start enumerating. The new site looks nicer but the basics still apply.

Tools: `nmap`, `gobuster` (or `feroxbuster` / `dirb`)

Hints:
- Run a service scan
- Check `/robots.txt`
- It's a Python web app behind a reverse proxy, pay attention to response headers

| # | Question | Answer |
|---|----------|--------|
| 1 | How many open ports does the target have? | `2` |
| 2 | What web framework is the application built on? | `Flask` |
| 3 | What admin path is disallowed in `/robots.txt`? | `/admin` |

---

## Task 2 - The pawn structure (auth & JWT)

Register a user. Look at the cookie you get back. Hikaru picked the algorithm but didn't bother with a strong key.

Hints:
- The session cookie is a JWT. Decode it
- Signed with HS256 and a *short* secret. Crack it offline with `jwt_tool`, `john`, or `hashcat -m 16500`
- `rockyou.txt` is enough
- Once you have the secret, forge a token with a different role

| # | Question | Answer |
|---|----------|--------|
| 4 | What signing algorithm does the JWT use? | `HS256` |
| 5 | What is the JWT signing secret? | `gambit` |
| 6 | What `role` value gives access to the admin panel? | `admin` |

---

## Task 3 - The middlegame combination (SSTI)

You can reach `/admin` now. See what it lets you do. Magnus wanted "dynamic announcements" and Hikaru gave him exactly that.

Hints:
- The announcement form renders your input as a Jinja2 template
- Try `{{ 7*7 }}` first. If it shows `49`, you have SSTI
- Jinja2 SSTI is well documented, pick whatever RCE gadget you prefer
- The shell you get is **not** root and it's not magnus

| # | Question | Answer |
|---|----------|--------|
| 7 | What template engine is exploitable on the admin panel? | `Jinja2` |
| 8 | What does `{{ 7*7 }}` render to as a sanity check? | `49` |
| 9 | What user does the web application run as? | `gambit` |

---

## Task 4 - Trading down (lateral movement)

You've got a shell as a service user. Magnus is on this box too. Find a way to get to him.

Hints:
- Hikaru loves config files. Look around `/opt/gambit/`
- File permissions matter. What can the `gambit` group read?
- Magnus has a habit of reusing passwords

| # | Question | Answer |
|---|----------|--------|
| 10 | What file under `/opt/gambit/` leaks credentials? | `.env` |
| 11 | What is Magnus's SSH password? | `R00k_Sacr1f1ce!` |
| 12 | What is the user flag? | `THM{j0t-th3-secret}` |

---

## Task 5 - The endgame (privilege escalation)

Nothing interesting in Magnus's home directory. The good stuff is in `/opt/gambit/`. Hikaru built a "helper binary" that wraps the chess engine.

Hints:
- Look for SUID binaries: `find / -perm -4000 -type f 2>/dev/null`
- Read what the binary does. How does it build the command it runs?
- A semicolon goes a long way

| # | Question | Answer |
|---|----------|--------|
| 13 | What SUID binary in `/opt/gambit/` is exploitable? | `gambit-analyze` |
| 14 | What class of vulnerability does the binary contain? | `command injection` |
| 15 | What is the root flag? | `THM{ch3ckm4t3_2_p4ssed_p4wn}` |

---

## Task 6 - Post-game analysis

| # | Question | Answer |
|---|----------|--------|
| 16 | What single change to the JWT setup would have prevented forgery? | `Use a strong random secret` |
| 17 | What Flask function should never be called on user input? | `render_template_string` |
| 18 | What permission bit makes the analyzer dangerous? | `SUID` |
