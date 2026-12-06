#!/usr/bin/env bash
# 起卦三法全量对照：Swift 实现 vs JS 原型引擎
#
#   ./verify.sh          用已有基准数据跑对照
#   ./verify.sh --regen  重新生成基准数据再跑对照
set -euo pipefail

PKG_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$PKG_DIR/../.." && pwd)"
REF_DIR="$REPO_DIR/tools/reference"
CACHE_DIR="${TMPDIR:-/tmp}/qigua-cache"

mkdir -p "$CACHE_DIR/clang" "$CACHE_DIR/spm"

if [ "${1:-}" = "--regen" ] || [ ! -f "$REF_DIR/golden/qigua-gua.tsv" ]; then
  echo "▸ 生成基准数据（JS 原型引擎）…"
  (cd "$REF_DIR" && node gen-qigua.js)
fi

echo "▸ 编译起卦核心…"
cd "$PKG_DIR"
CLANG_MODULE_CACHE_PATH="$CACHE_DIR/clang" \
  swift build --disable-sandbox --cache-path "$CACHE_DIR/spm" --scratch-path "$CACHE_DIR/build" 2>&1 \
  | grep -Ev '^(warning: .*org\.swift\.swiftpm|Building for)' || true

for file in qigua-gua qigua-xlr qigua-najia; do
  "$CACHE_DIR/build/debug/qigua-verify" "$REF_DIR/golden/$file.tsv"
done
