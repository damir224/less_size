#!/bin/bash
#
# less_size — установка автосжатия записей экрана.
#
# Что делает:
#   • ставит рабочие копии скриптов в ~/.local/bin (вне защиты TCC — иначе
#     фоновый агент launchd не сможет их запустить из ~/Documents и т.п.);
#   • ставит LaunchAgent, который следит за ~/Recordings и сжимает новые записи;
#   • перенаправляет запись экрана (Cmd+Shift+5) в ~/Recordings.
#
# Всё обратимо: ./uninstall.sh
#
set -e

HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="$HOME/.local/bin"
REC="$HOME/Recordings"
LABEL="com.user.less_size"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

# --- зависимости ---
missing=""
command -v HandBrakeCLI >/dev/null || missing="$missing handbrake"
command -v ffprobe      >/dev/null || missing="$missing ffmpeg"
if [ -n "$missing" ]; then
  echo "✗ Не хватает зависимостей:$missing"
  echo "  Установи их и повтори:"
  echo "      brew install$missing"
  command -v brew >/dev/null || echo "  (сначала поставь Homebrew: https://brew.sh)"
  exit 1
fi

# --- рабочие копии скриптов ---
mkdir -p "$BIN" "$REC"
install -m 755 "$HERE/less_size"           "$BIN/less_size"
install -m 755 "$HERE/watch_recordings.sh" "$BIN/watch_recordings.sh"

# --- LaunchAgent (генерируем под текущего пользователя) ---
mkdir -p "$HOME/Library/LaunchAgents"
cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>Label</key>
	<string>$LABEL</string>
	<key>ProgramArguments</key>
	<array>
		<string>$BIN/watch_recordings.sh</string>
	</array>
	<key>WatchPaths</key>
	<array>
		<string>$REC</string>
	</array>
	<key>StandardOutPath</key>
	<string>$REC/.less_size.log</string>
	<key>StandardErrorPath</key>
	<string>$REC/.less_size.log</string>
</dict>
</plist>
PLIST

launchctl unload "$PLIST" 2>/dev/null || true
launchctl load "$PLIST"

# --- запись экрана → ~/Recordings ---
defaults write com.apple.screencapture location "$REC"
killall SystemUIServer 2>/dev/null || true

echo "✓ Готово."
echo "  • Cmd+Shift+5 теперь пишет в ~/Recordings"
echo "  • новые записи сжимаются сами (1080p), оригинал → Корзина"
echo "  • рабочие скрипты: ~/.local/bin/  ·  лог: ~/Recordings/.less_size.log"
echo "  Откатить: ./uninstall.sh"
