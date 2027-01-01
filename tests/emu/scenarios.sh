#!/usr/bin/env bash
# No snapshots are written. All keyboard actions affect only an in-memory copy.
set -euo pipefail
src=$(realpath "${1:?YuzuCE source}")
state=$(realpath "${2:?initial snapshot}")
mode=${3:?errors, demo, native, upgrade, conflict, preferences, archive_full, gc, tight, or onblock}
if [[ $mode == onblock ]]; then
  block=$(realpath "${4:?ONBLOCK.8xp}")
  entry=$(realpath "${5:?YENTRY.8xp}")
fi
dir=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if [[ -n ${SCENARIO_RUNNER:-} ]]; then
    runner=$(realpath "$SCENARIO_RUNNER")
else
    runner="$tmp/scenario"
    bash "$dir/build_scenario.sh" "$src" "$runner"
fi
case "$mode" in
  onblock)
    python3 -B "$dir/onblock.py" "$runner" "$state" "$tmp/out" "$block" "$entry" ;;
  errors|native)
    python3 -B "$dir/errors.py" "$runner" "$state" "$tmp/out" "--$mode" ;;
  gc|toggle_full|archive_full|tight|gc_seed|tight_seed|archive_full_seed)
    python3 -B "$dir/recovery.py" "$runner" "$state" "$tmp/out" "$dir/../../build/${PARADOX_EDITION:-Paradox-UI}/PARADOX.8xp" "$mode" ;;
  preferences|after_return|demo)
    python3 -B "$dir/$mode.py" "$runner" "$state" "$tmp/out" ;;
  from_base|upgrade|conflict)
    python3 -B "$dir/upgrade.py" "$runner" "$dir/../../build/${PARADOX_EDITION:-Paradox-UI}/PARADOX.8xp" "$state" "$tmp/out" "$mode" ;;
  *) echo 'Unknown scenario' >&2; exit 2 ;;
esac
