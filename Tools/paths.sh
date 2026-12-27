# Run from the root of Blog. The helper verifies both the mount and the volume ID.
paths=$(python3 "$HOME/.codex/skills/tb5-build-cache/scripts/tb5_paths.py" --project "$PWD") || return 1
value() { printf '%s' "$paths" | python3 -c 'import sys,json;print(json.load(sys.stdin)[sys.argv[1]])' "$1"; }
BLOG_BUILD_ROOT="$(value build_root)" || return 1
export BLOG_BUILD_ROOT
export PYTHONPYCACHEPREFIX="$(value python_bytecode)" PIP_CACHE_DIR="$(value pip_cache)"
export npm_config_cache="$(value npm_cache)"
export CLANG_MODULE_CACHE_PATH="$BLOG_BUILD_ROOT/clang"
swiftpm() {
    action=$1; shift
    swift "$action" --scratch-path "$BLOG_BUILD_ROOT/swiftpm" --cache-path "$(value swiftpm_cache)" "$@"
}
