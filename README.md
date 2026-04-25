# Gambit CTF

Sequel to **Checkmate**. Same chess club, different bugs. Medium difficulty.

Magnus got owned in Checkmate so he hired a contractor ("Hikaru Consulting") to rebuild the site in Flask with JWT auth. The contractor cut corners. You crack a weak JWT secret, get SSTI on the admin panel, find SSH creds in a config file left lying around, and pop root through a SUID binary that doesn't sanitize its input.

`JWT crack -> SSTI -> lateral move (.env leak) -> SUID command injection -> root`

## Files

```
ctf-gambit/
├── Dockerfile
├── webapp/                     # Vulnerable Flask app
│   ├── app.py                  # Weak JWT secret + SSTI sink
│   ├── requirements.txt
│   ├── robots.txt
│   ├── templates/
│   │   ├── base.html
│   │   ├── index.html
│   │   ├── about.html
│   │   ├── login.html
│   │   ├── register.html
│   │   ├── dashboard.html
│   │   └── admin.html
│   └── static/style.css
├── setup/
│   ├── analyzer.c              # SUID privesc target
│   ├── apache-gambit.conf      # Apache reverse-proxy vhost
│   ├── entrypoint.sh           # Docker entrypoint
│   ├── init_db.py              # Seeds the SQLite DB
│   └── setup_vm.sh             # Bare-metal / VirtualBox setup
└── room/
    ├── room-description.md     # Tasks, questions, answers
    └── writeup.md              # Full walkthrough
```

## Running it

### Docker (fastest)

```bash
cd ctf-gambit
docker build -t gambit-ctf .
docker run -d -p 2222:22 -p 8080:80 --name gambit gambit-ctf
```

Then:
- Web: http://localhost:8080
- SSH: `ssh magnus@localhost -p 2222` (password in the writeup)

### VirtualBox VM

```bash
# Start with a fresh Ubuntu 22.04 Server VM, copy this directory in, then:
sudo bash setup/setup_vm.sh
```
Export as OVA from VirtualBox when done.

## Attack chain

1. nmap finds 22 + 80, `/about` confirms Flask and mentions "Hikaru Consulting"
2. Register an account, grab the session cookie -- it's a JWT (HS256)
3. Signing secret is `gambit`, which is in rockyou.txt. Crack with `jwt_tool`, `john`, or `hashcat`
4. Forge a token with `role: admin`, load `/admin`
5. The announcement form calls `render_template_string()` on your input. SSTI, RCE as `gambit`
6. `/opt/gambit/.env` is group-readable, has Magnus's SSH password in it
7. SSH as `magnus`, grab user flag
8. `/opt/gambit/gambit-analyze` is SUID root, passes `argv[1]` straight into `system()`. Semicolon injection, root shell
9. Root flag

## Difficulty

Medium. If you've done a few easy boxes and want to try JWT forgery + SSTI, this is a good next step.

## Relation to Checkmate

Standalone box. You don't need to have done Checkmate. The story follows from it but the techniques don't overlap: no IDOR, no Python library hijacking. Magnus learned *some* lessons.
