#!/bin/bash
# Выключить автосжатие и вернуть запись экрана на Рабочий стол.
PLIST="$HOME/Library/LaunchAgents/com.user.less_size.plist"
BIN="$HOME/.local/bin"

launchctl unload "$PLIST" 2>/dev/null || true
rm -f "$PLIST"
rm -f "$BIN/less_size" "$BIN/watch_recordings.sh"
defaults delete com.apple.screencapture location 2>/dev/null || true
killall SystemUIServer 2>/dev/null || true

echo "✓ Откачено."
echo "  • запись экрана снова сохраняется на Рабочий стол"
echo "  • автосжатие выключено, скрипты из ~/.local/bin удалены"
echo "  • папка ~/Recordings и файлы в ней не тронуты"
