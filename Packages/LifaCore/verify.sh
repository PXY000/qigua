#!/usr/bin/env bash
# 历法全量对照：Swift 实现 vs lunar-javascript 基准
#
#   ./verify.sh          用已有基准数据跑对照
#   ./verify.sh --regen  重新生成基准数据后再跑对照
set -euo pipefail

PKG_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$PKG_DIR/../.." && pwd)"
REF_DIR="$REPO_DIR/tools/reference"
CACHE_DIR="${TMPDIR:-/tmp}/qigua-cache"

mkdir -p "$CACHE_DIR/clang" "$CACHE_DIR/spm"

if [ "${1:-}" = "--regen" ] || [ ! -f "$REF_DIR/golden/lifa-day.tsv" ]; then
  echo "▸ 生成基准数据（lunar-javascript）…"
  (cd "$REF_DIR" && node gen-lifa.js)
fi

echo "▸ 编译历法核心…"
cd "$PKG_DIR"
CLANG_MODULE_CACHE_PATH="$CACHE_DIR/clang" \
  swift build --disable-sandbox --cache-path "$CACHE_DIR/spm" --scratch-path "$CACHE_DIR/build" 2>&1 \
  | grep -Ev '^(warning: .*org\.swift\.swiftpm|Building for)' || true

for file in lifa-day lifa-hour; do
  "$CACHE_DIR/build/debug/lifa-verify" "$REF_DIR/golden/$file.tsv"
done
