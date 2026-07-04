#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

VENV_DIR="${VENV_DIR:-$ROOT_DIR/.venv}"
HOST="${SIDECAR_HOST:-127.0.0.1}"
PORT="${SIDECAR_PORT:-42001}"
DEBUG_MODE="${DEBUG_MODE:-true}"
INSTALL_DEPS=false

usage() {
  cat <<'EOF'
Start the Knowraa Python sidecar in development mode.

Usage:
  ./dev.sh [--install]

Options:
  --install   Install Python dependencies into .venv before starting

Environment:
  SIDECAR_HOST   Bind address (default: 127.0.0.1)
  SIDECAR_PORT   Listen port (default: 42001)
  DEBUG_MODE     Enable /debug routes (default: true)
  VENV_DIR       Virtualenv path (default: sidecar/.venv)

Examples:
  ./dev.sh
  ./dev.sh --install
  DEBUG_MODE=false ./dev.sh
EOF
}

for arg in "$@"; do
  case "$arg" in
    --install)
      INSTALL_DEPS=true
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ ! -d "$VENV_DIR" ]]; then
  echo "Creating virtualenv at $VENV_DIR"
  python3 -m venv "$VENV_DIR"
fi

# shellcheck disable=SC1091
source "$VENV_DIR/bin/activate"

if [[ "$INSTALL_DEPS" == true ]]; then
  python -m pip install --upgrade pip
  if [[ "$(uname -s)" == "Darwin" && "$(uname -m)" == "arm64" ]]; then
    pip install -r requirements-apple-silicon.txt
  else
    pip install -r requirements.txt
  fi
elif ! python -c "import uvicorn" >/dev/null 2>&1; then
  echo "uvicorn is not installed. Run ./dev.sh --install first." >&2
  exit 1
fi

export DEBUG_MODE

echo "Starting Knowraa sidecar (dev)"
echo "  URL:        http://${HOST}:${PORT}"
echo "  DEBUG_MODE: ${DEBUG_MODE}"
echo "  Reload:     enabled"
echo

exec uvicorn main:app \
  --host "$HOST" \
  --port "$PORT" \
  --reload
