#!/bin/sh
set -e

php /usr/local/bin/bootstrap.php

# Render and similar platforms inject $PORT; default to 80 locally.
PORT="${PORT:-80}"
sed -ri "s/^Listen .*/Listen ${PORT}/" /etc/apache2/ports.conf

# Wait for Postgres (the app die()s if it can't connect on first request)
if [ -n "$DB_HOST" ]; then
  i=0
  until php -r '
    try { new PDO("pgsql:host=".getenv("DB_HOST").";port=".(getenv("DB_PORT")?:5432).";dbname=".getenv("DB_NAME"), getenv("DB_USER"), getenv("DB_PASS")); exit(0); }
    catch (Exception $e) { exit(1); }' ; do
    i=$((i+1)); [ "$i" -ge 30 ] && { echo "[workhub] DB not reachable, starting anyway"; break; }
    echo "[workhub] waiting for database... ($i)"; sleep 2
  done
fi

exec "$@"