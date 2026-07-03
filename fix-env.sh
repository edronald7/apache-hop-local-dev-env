#!/usr/bin/env bash
# =============================================================================
# fix-env.sh - Render the Hop environment config from .env
# =============================================================================
# Apache Hop does NOT read OS environment variables as ${...} variables
# (see https://github.com/apache/hop/issues/3634). The database connection in
# metadata/rdbms/postgres-dev.json references ${POSTGRES_HOST}, ${POSTGRES_PASSWORD},
# etc., so those variables must be defined in a Hop *environment* config file.
#
# That file (config/<env>-env.json) carries the DB password and is gitignored,
# so it cannot be committed - it has to be rendered locally from your .env.
# That is the sole job of this script.
# =============================================================================
set -euo pipefail

cd "$(dirname "$0")"

# --- Ensure .env exists ------------------------------------------------------
if [[ ! -f .env ]]; then
  echo "==> .env not found, creating it from .env.example"
  cp .env.example .env
  echo "    Edit .env with your PostgreSQL credentials, then run this script again."
  exit 0
fi

# Load .env (export every variable defined in it)
set -a
# shellcheck disable=SC1091
source .env
set +a

HOP_ENVIRONMENT_NAME="${HOP_ENVIRONMENT_NAME:-dev}"
ENV_FILE="config/${HOP_ENVIRONMENT_NAME}-env.json"

# --- Render the Hop environment config file ----------------------------------
mkdir -p config
echo "==> Generating ${ENV_FILE} from .env"
cat > "${ENV_FILE}" <<JSON
{
  "variables": [
    { "name": "POSTGRES_HOST", "value": "${POSTGRES_HOST:-host.docker.internal}", "description": "Hostname of the external PostgreSQL server" },
    { "name": "POSTGRES_PORT", "value": "${POSTGRES_PORT:-5432}", "description": "PostgreSQL port" },
    { "name": "POSTGRES_DB", "value": "${POSTGRES_DB:-hop}", "description": "PostgreSQL database name" },
    { "name": "POSTGRES_USER", "value": "${POSTGRES_USER:-hop}", "description": "PostgreSQL user" },
    { "name": "POSTGRES_PASSWORD", "value": "${POSTGRES_PASSWORD:-hop}", "description": "PostgreSQL password" }
  ]
}
JSON

echo ""
echo "Done. Now start the environment with:"
echo "    docker compose up -d"
echo ""
echo "  Hop Web GUI   -> http://localhost:${HOP_WEB_PORT:-8080}/ui"
echo "  Hop Server    -> http://localhost:${HOP_SERVER_PORT:-8181}"
