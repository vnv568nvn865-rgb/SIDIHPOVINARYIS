#!/usr/bin/env bash
# Headless preflight: import all project resources and boot the configured main scene.
# Avoid standalone --check-only --script calls: they run outside the normal project
# startup context and can falsely report configured autoload singletons as missing.
set -Eeuo pipefail

GODOT_BIN="${GODOT_BIN:-godot}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="${RUNNER_TEMP:-/tmp}/godot-preflight-logs"
mkdir -p "$LOG_DIR"
cd "$ROOT_DIR"

fail_if_logged_error() {
  local log_file="$1"
  if grep -nE '(^|[[:space:]])(ERROR|SCRIPT ERROR|Parse Error):' "$log_file"; then
    echo "::error::Godot reported an error. See $log_file"
    return 1
  fi
}

run_stage() {
  local label="$1"
  local log_file="$2"
  shift 2
  echo "::group::$label"
  if ! "$@" 2>&1 | tee "$log_file"; then
    echo "::error::$label failed."
    echo "::endgroup::"
    return 1
  fi
  if ! fail_if_logged_error "$log_file"; then
    echo "::endgroup::"
    return 1
  fi
  echo "::endgroup::"
}

run_stage "Prepare bundled CC0 forest assets" "$LOG_DIR/assets.log" bash scripts/prepare_assets.sh

run_stage "Import and scan project resources" "$LOG_DIR/import.log" \
  "$GODOT_BIN" --headless --editor --path "$ROOT_DIR" --quit

run_stage "Validate all campaign stage catalogs and biome textures" "$LOG_DIR/stage-assets.log" \
  "$GODOT_BIN" --headless --path "$ROOT_DIR" --script res://scripts/stage_asset_smoke.gd

run_stage "Validate all 15 stage layouts against the shared prototype" "$LOG_DIR/stage-layouts.log" \
  "$GODOT_BIN" --headless --path "$ROOT_DIR" --script res://scripts/stage_layout_smoke.gd

run_stage "Boot configured main scene and compile its dependencies (headless)" "$LOG_DIR/main-scene.log" \
  "$GODOT_BIN" --headless --path "$ROOT_DIR" --quit-after 60

run_stage "Boot gameplay scene and compile its dependencies (headless)" "$LOG_DIR/combat.log" \
  "$GODOT_BIN" --headless --path "$ROOT_DIR" res://scenes/combat_test.tscn --quit-after 60

echo "Godot headless preflight passed."
