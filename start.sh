#!/bin/sh
set -eu
cd "$(dirname "$0")"
root=$(python3 "$HOME/.codex/skills/tb5-build-cache/scripts/tb5_paths.py" --project "$PWD" | python3 -c 'import json,sys;print(json.load(sys.stdin)["build_root"])')
dir="$root/wordpress"
grep -Fxq "DATA_DIR=$dir" .env && test -s "$dir/site/wp-config.php" && test -d "$dir/mysql/blog" || {
    echo "Restored site or database missing. Check TB5 and .env." >&2
    exit 1
}
docker compose up -d --wait
curl --fail --silent --show-error --retry 5 --retry-connrefused --output /dev/null http://127.0.0.1:8787/
echo http://127.0.0.1:8787/
