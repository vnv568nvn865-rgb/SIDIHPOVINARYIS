#!/usr/bin/env bash
set -Eeuo pipefail
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ASSET_DIR="$ROOT_DIR/assets/forest"
QUATERNIUS_DIR="$ASSET_DIR/quaternius"
mkdir -p "$ASSET_DIR" "$QUATERNIUS_DIR"

base64 --decode "$ASSET_DIR/kaykit_forest.glb.b64" > "$ASSET_DIR/kaykit_forest.glb"
test -s "$ASSET_DIR/kaykit_forest.glb"

for model in CommonTree_1 CommonTree_2 CommonTree_3 CommonTree_4 CommonTree_5 Grass_Common_Tall Grass_Common_Short Grass_Wispy_Short Grass_Wispy_Tall; do
  if [[ -f "$QUATERNIUS_DIR/$model.bin.b64" ]]; then
    base64 --decode "$QUATERNIUS_DIR/$model.bin.b64" > "$QUATERNIUS_DIR/$model.bin"
    test -s "$QUATERNIUS_DIR/$model.bin"
  fi
done

for texture in Bark_NormalTree.png Bark_NormalTree_Normal.png Leaves_NormalTree_C.png Grass.png; do
  if [[ -f "$QUATERNIUS_DIR/$texture.b64" ]]; then
    base64 --decode "$QUATERNIUS_DIR/$texture.b64" > "$QUATERNIUS_DIR/$texture"
    test -s "$QUATERNIUS_DIR/$texture"
  fi
done

echo "Prepared bundled CC0 forest and Quaternius nature assets."
