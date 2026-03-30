#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TARGET="${1:-LEVEL3}"
MODE="${2:-gui}"

case "$TARGET" in
  LEVEL1|LEVEL2|LEVEL3|LEVEL4) ;;
  *)
    echo "usage: $0 [LEVEL1|LEVEL2|LEVEL3|LEVEL4] [gui|headless]" >&2
    exit 2
    ;;
esac

SRC_DIR="$ROOT/work/src/${TARGET,,}"
OUT_FILE="$ROOT/work/build/${TARGET}.COM"
IMAGE="$ROOT/work/img/pmtest.img"
GUI_CFG="$ROOT/work/scripts/.bochsrc.runtime"
HEADLESS_CFG="$ROOT/work/scripts/.bochsrc.headless"

(cd "$SRC_DIR" && nasm "${TARGET,,}.asm" -o "$OUT_FILE")
mcopy -o -i "$IMAGE" "$OUT_FILE" "::${TARGET}.COM"

if [[ "$MODE" == "headless" ]]; then
  exec bochs -q -f "$HEADLESS_CFG"
fi

exec bochs -q -f "$GUI_CFG"
