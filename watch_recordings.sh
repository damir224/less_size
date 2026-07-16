#!/bin/bash
# Вызывается launchd (WatchPaths), когда в ~/Recordings что-то меняется.
# Находит новые .mov без готового .mp4 и сжимает их через less_size.
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

DIR="$HOME/Recordings"
LESS="$(cd "$(dirname "$0")" && pwd)/less_size"   # less_size лежит рядом с этим скриптом
LOCK="$DIR/.less_size.lock"
export LESS_SIZE_HEIGHT=1080

# атомарный замок: если уже работает другой экземпляр — тихо выходим
mkdir "$LOCK" 2>/dev/null || exit 0
trap 'rmdir "$LOCK" 2>/dev/null' EXIT

find "$DIR" -maxdepth 1 -iname '*.mov' -print0 | while IFS= read -r -d '' f; do
  [[ -f "${f%.*}.mp4" ]] && continue   # уже сжат
  "$LESS" "$f"                          # less_size сам подождёт, пока файл допишется
done
