#!/usr/bin/env bash
# Jalankan tools/balance_sim dengan direktori user:// yang terasing, supaya
# harness tidak pernah membaca atau menulis save pemain sebenar.
#
# Guna:
#   tools/run_balance.sh                      # --check pada 1000 larian
#   tools/run_balance.sh --runs=200 --quests=q_1_1
#   GODOT=/path/to/godot tools/run_balance.sh --check
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
godot_bin="${GODOT:-godot}"

if ! command -v "$godot_bin" >/dev/null 2>&1; then
	echo "Godot tidak dijumpai: '$godot_bin'. Set GODOT=/laluan/ke/godot." >&2
	exit 127
fi

iso_dir="$repo_root/.godot/agent/run_balance_home"
rm -rf "$iso_dir"
mkdir -p "$iso_dir/data" "$iso_dir/config" "$iso_dir/cache" "$iso_dir/appdata"
cleanup() { rm -rf "$iso_dir"; }
trap cleanup EXIT INT TERM

# user:// ikut APPDATA pada Windows dan XDG_DATA_HOME pada Linux/macOS.
if command -v cygpath >/dev/null 2>&1; then
	export APPDATA="$(cygpath -w "$iso_dir/appdata")"
else
	export APPDATA="$iso_dir/appdata"
fi
export XDG_DATA_HOME="$iso_dir/data"
export XDG_CONFIG_HOME="$iso_dir/config"
export XDG_CACHE_HOME="$iso_dir/cache"

echo "user:// terasing di $iso_dir" >&2

if [ "$#" -eq 0 ]; then
	set -- --check
fi

"$godot_bin" --headless --path "$repo_root" res://tools/balance_sim.tscn -- "$@"
