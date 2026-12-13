#!/usr/bin/env bash
# One-time setup of the backend services inside a GitHub Codespace, as native processes (no Docker):
# PostgreSQL 18 + pgvector, Valkey, Keycloak (with the Pandit Ji realm) and a Python 3.12 venv.
# Development and testing only. Run from the repository root:  bash scripts/codespace/setup.sh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
KEYCLOAK_VERSION="26.0.8"
KEYCLOAK_HOME="$HOME/keycloak-$KEYCLOAK_VERSION"
VENV="$HOME/.venvs/pandit"

sudo apt-get update -qq || true
sudo apt-get install -y -qq postgresql-common >/dev/null
sudo /usr/share/postgresql-common/pgdg/apt.postgresql.org.sh -y >/dev/null
sudo apt-get install -y -qq postgresql-18 postgresql-18-pgvector >/dev/null
sudo apt-get install -y -qq valkey-server >/dev/null || sudo apt-get install -y -qq redis-server >/dev/null

sudo pg_ctlcluster 18 main start || true
PG_PORT="$(pg_lsclusters -h | awk '$1==18 {print $3}')"
sudo su postgres -c "psql -p $PG_PORT -v ON_ERROR_STOP=1" <<'SQL'
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'pandit') THEN
    CREATE ROLE pandit LOGIN SUPERUSER PASSWORD 'pandit';  -- local development database only
  END IF;
END $$;
SELECT 'CREATE DATABASE pandit OWNER pandit'
  WHERE NOT EXISTS (SELECT 1 FROM pg_database WHERE datname = 'pandit')\gexec
SQL

if [ ! -x "$KEYCLOAK_HOME/bin/kc.sh" ]; then
  url="https://github.com/keycloak/keycloak/releases/download/$KEYCLOAK_VERSION/keycloak-$KEYCLOAK_VERSION.tar.gz"
  curl -fsSL -o /tmp/keycloak.tar.gz "$url"
  echo "$(curl -fsSL "$url.sha1" | awk '{print $1}')  /tmp/keycloak.tar.gz" | sha1sum -c -
  tar -xzf /tmp/keycloak.tar.gz -C "$HOME"
  rm /tmp/keycloak.tar.gz
fi

[ -x "$VENV/bin/python" ] || /usr/bin/python3.12 -m venv "$VENV" || {
  sudo apt-get install -y -qq python3.12-venv >/dev/null
  /usr/bin/python3.12 -m venv "$VENV"
}
cd "$ROOT"
"$VENV/bin/pip" install -q --upgrade pip
"$VENV/bin/pip" install -q \
  -e packages/contracts -e packages/shared -e services/astro-engine -e services/rule-engine \
  -e services/agent -e services/knowledge -e services/verification \
  -e infrastructure/migrations -e "server[dev]"

echo "setup complete"
