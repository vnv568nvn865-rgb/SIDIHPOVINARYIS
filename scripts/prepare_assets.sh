#!/usr/bin/env bash
set -Eeuo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ASSET_DIR="$ROOT_DIR/assets/forest"
mkdir -p "$ASSET_DIR"
base64 --decode "$ASSET_DIR/kaykit_forest.glb.b64" > "$ASSET_DIR/kaykit_forest.glb"
test -s "$ASSET_DIR/kaykit_forest.glb"
echo "Prepared CC0 forest GLB asset."
