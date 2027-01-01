#!/usr/bin/env bash
# Headless preflight: import resources, parse every GDScript, then boot the main scene.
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

run_stage "Import project resources" "$LOG_DIR/import.log" \
  "$GODOT_BIN" --headless --editor --path "$ROOT_DIR" --quit

mapfile -d '' scripts < <(find "$ROOT_DIR/scripts" -type f -name '*.gd' -print0 | sort -z)
if [[ ${#scripts[@]} -eq 0 ]]; then
  echo "::error::No GDScript files found under scripts/."
  exit 1
fi

for script in "${scripts[@]}"; do
  relative="${script#"$ROOT_DIR"/}"
  safe_name="${relative//\//_}"
  run_stage "Parse $relative" "$LOG_DIR/$safe_name.log" \
    "$GODOT_BIN" --headless --path "$ROOT_DIR" --check-only --script "$relative"
done

run_stage "Boot configured main scene (headless)" "$LOG_DIR/main-scene.log" \
  "$GODOT_BIN" --headless --path "$ROOT_DIR" --quit-after 30

echo "Godot headless preflight passed."
