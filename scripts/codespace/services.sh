#!/usr/bin/env bash
# Start or stop the backend and its services inside a GitHub Codespace (after setup.sh).
#   bash scripts/codespace/services.sh start|stop|status
# Forward the ports to the development machine with:
#   gh codespace ports forward 8000:8000 8081:8081 -c <codespace-name>
# Development and testing only: the database and admin passwords below are local placeholders.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
KEYCLOAK_HOME="$HOME/keycloak-26.0.8"
VENV="$HOME/.venvs/pandit"
RUN="$HOME/.pandit-run"
mkdir -p "$RUN"

export APP_ENV=development
export DATABASE_URL="${DATABASE_URL:-postgresql+psycopg://pandit:pandit@localhost:5432/pandit}"
export VALKEY_URL="${VALKEY_URL:-redis://localhost:6379/0}"
export AUTH_ISSUER_URL="${AUTH_ISSUER_URL:-http://localhost:8081/realms/pandit-ji}"
export CORS_ORIGINS="${CORS_ORIGINS:-http://localhost:3000}"

spawn() { # name, command...
  local name="$1"; shift
  if [ -f "$RUN/$name.pid" ] && kill -0 "$(cat "$RUN/$name.pid")" 2>/dev/null; then return; fi
  setsid nohup "$@" >"$RUN/$name.log" 2>&1 < /dev/null &
  echo $! >"$RUN/$name.pid"
}

wait_for() { # url
  for _ in $(seq 1 90); do
    curl -sf "$1" >/dev/null && return 0
    sleep 2
  done
  echo "timed out waiting for $1" >&2
  return 1
}

start() {
  sudo pg_ctlcluster 18 main start || true
  if command -v valkey-server >/dev/null; then spawn valkey valkey-server --port 6379
  else spawn valkey redis-server --port 6379; fi

  mkdir -p "$KEYCLOAK_HOME/data/import"
  cp "$ROOT/infrastructure/keycloak/pandit-ji-realm.json" "$KEYCLOAK_HOME/data/import/"
  spawn keycloak env JAVA_HOME="$(ls -d /usr/local/sdkman/candidates/java/21* | head -1)" \
    KEYCLOAK_ADMIN=admin KEYCLOAK_ADMIN_PASSWORD=admin-local-only \
    "$KEYCLOAK_HOME/bin/kc.sh" start-dev --import-realm --http-port=8081
  wait_for http://localhost:8081/realms/pandit-ji/.well-known/openid-configuration

  cd "$ROOT/infrastructure/migrations" && "$VENV/bin/alembic" upgrade head
  cd "$ROOT/server"
  spawn server "$VENV/bin/uvicorn" pandit_server.main:app --host 127.0.0.1 --port 8000
  spawn worker "$VENV/bin/celery" -A pandit_server.jobs.celery_app worker --loglevel=INFO --concurrency=2
  wait_for http://localhost:8000/healthz
  status
}

stop() {
  for pid in "$RUN"/*.pid; do
    [ -f "$pid" ] || continue
    kill -- "-$(cat "$pid")" 2>/dev/null || true
    rm -f "$pid"
  done
  sudo pg_ctlcluster 18 main stop || true
}

status() {
  curl -s http://localhost:8000/readyz || echo "server not reachable"
  echo
}

case "${1:-start}" in
  start) start ;;
  stop) stop ;;
  status) status ;;
  *) echo "usage: $0 start|stop|status" >&2; exit 2 ;;
esac
