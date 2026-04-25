# For TryHackMe OVA: change to "FROM ubuntu:22.04" and install python3 manually
FROM python:3.12-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y \
    apache2 \
    openssh-server \
    fail2ban \
    sudo \
    build-essential \
    stockfish \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Users: magnus (admin / SSH user) and gambit (service user the Flask app runs as)
RUN useradd -m -s /bin/bash magnus && echo 'magnus:R00k_Sacr1f1ce!' | chpasswd
RUN useradd -r -m -s /bin/bash gambit

# Webapp
COPY webapp/ /var/www/gambit/
RUN python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install --no-cache-dir -r /var/www/gambit/requirements.txt

# Database
COPY setup/init_db.py /tmp/init_db.py
RUN /opt/venv/bin/python3 /tmp/init_db.py && rm /tmp/init_db.py
RUN chown -R gambit:gambit /var/www/gambit

# Apache reverse proxy
COPY setup/apache-gambit.conf /etc/apache2/sites-available/gambit.conf
RUN a2enmod proxy proxy_http && a2dissite 000-default && a2ensite gambit

# SUID analyzer binary (the privesc target)
COPY setup/analyzer.c /tmp/analyzer.c
RUN mkdir -p /opt/gambit /var/log/gambit && \
    gcc /tmp/analyzer.c -o /opt/gambit/gambit-analyze && \
    rm /tmp/analyzer.c && \
    chown root:magnus /opt/gambit/gambit-analyze && \
    chmod 4750 /opt/gambit/gambit-analyze && \
    chown root:gambit /var/log/gambit && \
    chmod 775 /var/log/gambit

# Hikaru's "deployment env" — readable by the gambit group, leaks magnus's SSH password
RUN printf '# Gambit deployment env (Hikaru, do not commit)\nJWT_SECRET=gambit\nDB_PATH=/var/www/gambit/db/gambit.db\nSSH_DEPLOY_USER=magnus\nSSH_DEPLOY_PASS=R00k_Sacr1f1ce!\n' \
    > /opt/gambit/.env && \
    chown root:gambit /opt/gambit/.env && \
    chmod 640 /opt/gambit/.env

# Flags
RUN echo "THM{j0t-th3-secret}" > /home/magnus/user.txt && \
    chown magnus:magnus /home/magnus/user.txt && chmod 400 /home/magnus/user.txt

RUN echo "THM{ch3ckm4t3_2_p4ssed_p4wn}" > /root/root.txt && chmod 400 /root/root.txt

# SSH
RUN mkdir -p /var/run/sshd

RUN printf '[sshd]\nenabled = true\nport = ssh\nfilter = sshd\nlogpath = /var/log/auth.log\nmaxretry = 5\nbantime = 300\n' \
    > /etc/fail2ban/jail.local

COPY setup/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 22 80

CMD ["/entrypoint.sh"]
