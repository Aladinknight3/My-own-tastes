#!/usr/bin/env bash
set -euo pipefail

if [[ "${1:-}" == "django-admin" ]]; then
    # Allow the user to run custom management commands
    exec "$@"
fi 

if [[ "${DJANGO_NO_PINGDB:-}" != 1 ]]; then
    django-admin pingdb || {
        echo "[!] Database is not ready yet, will retry later" >&2
        exit 10
    }
fi

run-parts --regex '\w.*' --verbose /django_init.d

# Set an appropriate number of workers based on the available CPU cores
if [[ -z "${WEB_CONCURRENCY:-}" ]]; then
  WEB_CONCURRENCY="$(( $(nproc) * 4 ))"
  if [[ "$WEB_CONCURRENCY" -gt 16 ]]; then
    WEB_CONCURRENCY=16
  fi
fi

# Fetch WSGI application from Django settings
WSGI_APPLICATION="$(python3 -c 'import django; django.setup(); from django.conf import settings; print(settings.WSGI_APPLICATION)')"

# Fix the application module name: gunicorn requires 'module:variable' while Django uses 'module.variable'
WSGI_APPLICATION="${WSGI_APPLICATION%.*}:${WSGI_APPLICATION##*.}"

echo "[+] Running WSGI application '${WSGI_APPLICATION}' with uvicorn"
exec gunicorn \
    "${WSGI_APPLICATION}" \
    --config /gunicorn.conf.py \
    --workers "$WEB_CONCURRENCY" \
    --name "$APP_NAME" \
    --worker-class gevent \
    --bind "${HOST:-0.0.0.0}:${PORT:-8000}"
