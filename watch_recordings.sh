#!/bin/bash
# launchd не запускает второй экземпляр того же задания; общая с CLI блокировка — внутри less_size.
set -uo pipefail
shopt -s nullglob nocaseglob
DIR="$HOME/Recordings"
LESS="$(cd -- "$(dirname -- "$0")" && pwd)/less_size"
rc=0
for f in "$DIR"/*.mov; do
  [[ -f $f && ! -L $f ]] || continue
  [[ ! -e ${f%.*}.mp4 && ! -L ${f%.*}.mp4 ]] || continue
  LESS_SIZE_WATCH=1 "$LESS" "$f" || rc=$?
done
exit "$rc"
