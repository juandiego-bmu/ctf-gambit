#!/bin/bash
# Bare-metal / VirtualBox setup for the Gambit CTF.
# Tested on Ubuntu 22.04 Server.

set -e

if [ "$EUID" -ne 0 ]; then
    echo "Run as root."
    exit 1
fi

apt-get update
apt-get install -y \
    apache2 \
    python3 \
    python3-venv \
    python3-pip \
    openssh-server \
    fail2ban \
    sudo \
    build-essential \
    stockfish

# users
id magnus &>/dev/null || useradd -m -s /bin/bash magnus
echo 'magnus:R00k_Sacr1f1ce!' | chpasswd

id gambit &>/dev/null || useradd -r -m -s /bin/bash gambit

# webapp
mkdir -p /var/www/gambit
cp -r webapp/* /var/www/gambit/
chown -R gambit:gambit /var/www/gambit

# venv
python3 -m venv /opt/venv
/opt/venv/bin/pip install -r /var/www/gambit/requirements.txt

# database
/opt/venv/bin/python3 setup/init_db.py
chown -R gambit:gambit /var/www/gambit/db

# apache reverse proxy
a2enmod proxy proxy_http
a2dissite 000-default
cp setup/apache-gambit.conf /etc/apache2/sites-available/gambit.conf
a2ensite gambit
systemctl restart apache2

# SUID analyzer binary
mkdir -p /opt/gambit /var/log/gambit
gcc setup/analyzer.c -o /opt/gambit/gambit-analyze
chown root:magnus /opt/gambit/gambit-analyze
chmod 4750 /opt/gambit/gambit-analyze
chown root:gambit /var/log/gambit
chmod 775 /var/log/gambit

# deploy config, gambit group can read it for the app
cat > /opt/gambit/.env <<'EOF'
# Gambit deployment env (Hikaru, do not commit)
JWT_SECRET=gambit
DB_PATH=/var/www/gambit/db/gambit.db
SSH_DEPLOY_USER=magnus
SSH_DEPLOY_PASS=R00k_Sacr1f1ce!
EOF
chown root:gambit /opt/gambit/.env
chmod 640 /opt/gambit/.env

# Flags
echo "THM{j0t-th3-secret}" > /home/magnus/user.txt
chown magnus:magnus /home/magnus/user.txt
chmod 400 /home/magnus/user.txt

echo "THM{ch3ckm4t3_2_p4ssed_p4wn}" > /root/root.txt
chmod 400 /root/root.txt

# systemd service for the Flask app
cat > /etc/systemd/system/gambit.service <<'EOF'
[Unit]
Description=Gambit chess platform
After=network.target

[Service]
User=gambit
WorkingDirectory=/var/www/gambit
ExecStart=/opt/venv/bin/gunicorn --workers 2 --bind 127.0.0.1:5000 app:app
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now gambit.service

echo "Gambit setup complete."
