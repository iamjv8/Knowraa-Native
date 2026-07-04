#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

VENV_DIR="${VENV_DIR:-$ROOT_DIR/.venv}"
DEST="$ROOT_DIR/../KnowraaDesktop/Resources/knowraa-sidecar"

echo "Building knowraa-sidecar..."

if [[ ! -d "$VENV_DIR" ]]; then
  echo "Creating virtualenv at $VENV_DIR"
  python3 -m venv "$VENV_DIR"
fi

# shellcheck disable=SC1091
source "$VENV_DIR/bin/activate"

python -m pip install --upgrade pip

if [[ "$(uname -s)" == "Darwin" && "$(uname -m)" == "arm64" ]]; then
  pip install -r requirements-apple-silicon.txt
else
  pip install -r requirements.txt
fi

pip install pyinstaller

pyinstaller \
  --noconfirm \
  --clean \
  --onefile \
  --name knowraa-sidecar \
  --hidden-import mlx_lm \
  --hidden-import mlx_lm.utils \
  --hidden-import mlx_embedders \
  --hidden-import chromadb \
  --hidden-import chromadb.db.impl \
  --hidden-import pypdf2 \
  --hidden-import docx \
  --hidden-import sqlalchemy \
  --hidden-import aiosqlite \
  --hidden-import sse_starlette \
  --hidden-import huggingface_hub \
  main.py

mkdir -p "$(dirname "$DEST")"
cp dist/knowraa-sidecar "$DEST"
chmod +x "$DEST"

echo "✓ knowraa-sidecar built and copied to KnowraaDesktop/Resources/"
echo "  Add this file to Xcode as a Copy Files build phase targeting Executables"
