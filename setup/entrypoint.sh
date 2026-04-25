#!/bin/bash

service ssh start
service fail2ban start || true

# Run the Flask app as the dedicated `gambit` service user, behind gunicorn.
# Apache reverse-proxies port 80 to 127.0.0.1:5000.
runuser -u gambit -- /opt/venv/bin/gunicorn \
    --chdir /var/www/gambit \
    --workers 2 \
    --bind 127.0.0.1:5000 \
    --access-logfile - \
    --error-logfile - \
    app:app &

# Apache stays in the foreground so the container has a leader process.
exec apachectl -D FOREGROUND
