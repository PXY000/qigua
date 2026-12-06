#!/usr/bin/env bash
# 紫微排盘全量对照：Swift 实现 vs iztro 基准
#
#   ./verify.sh          用已有基准数据跑对照
#   ./verify.sh --regen  重新生成基准数据（约 90 秒）后再跑对照
set -euo pipefail

PKG_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$PKG_DIR/../.." && pwd)"
REF_DIR="$REPO_DIR/tools/reference"
GOLDEN="$REF_DIR/golden/ziwei-golden.tsv"
ANNUAL_GOLDEN="$REF_DIR/golden/ziwei-annual.tsv"
CACHE_DIR="${TMPDIR:-/tmp}/qigua-cache"

mkdir -p "$CACHE_DIR/clang" "$CACHE_DIR/spm"

if [ "${1:-}" = "--regen" ] || [ ! -f "$GOLDEN" ]; then
  echo "▸ 生成本命盘基准数据（iztro）…"
  (cd "$REF_DIR" && node gen-golden.js)
fi

if [ "${1:-}" = "--regen" ] || [ ! -f "$ANNUAL_GOLDEN" ]; then
  echo "▸ 生成流年层基准数据（iztro）…"
  (cd "$REF_DIR" && node gen-annual.js)
fi

echo "▸ 编译 Swift 排盘核心…"
cd "$PKG_DIR"
CLANG_MODULE_CACHE_PATH="$CACHE_DIR/clang" \
  swift build --disable-sandbox --cache-path "$CACHE_DIR/spm" --scratch-path "$CACHE_DIR/build" 2>&1 \
  | grep -Ev '^(warning: .*org\.swift\.swiftpm|Building for)' || true

echo "▸ 逐条对照…"
"$CACHE_DIR/build/debug/ziwei-verify" "$GOLDEN"
"$CACHE_DIR/build/debug/ziwei-verify" --annual "$ANNUAL_GOLDEN"
