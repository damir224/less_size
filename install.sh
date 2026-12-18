#!/bin/bash
set -eu
umask 077
export PATH="${PATH:-/usr/bin:/bin}:/opt/homebrew/bin:/usr/local/bin"
HERE=$(cd -- "$(dirname -- "$0")" && pwd)
BIN="$HOME/.local/bin" REC="$HOME/Recordings" STATE="$HOME/Library/Application Support/less_size" LOGS="$HOME/Library/Logs/less_size"
LABEL=com.user.less_size; DOMAIN="gui/$(id -u)"; AGENTS="$HOME/Library/LaunchAgents"; PLIST="$AGENTS/$LABEL.plist"
usage() { printf '%s\n' './install.sh [--auto | --manual]' '--manual: только CLI, настройки macOS не меняются.' 'Без аргументов или --auto: агент и общая папка для снимков и записей → ~/Recordings.' 'После проверки и сохранения MP4 оригинал отправляется в Корзину.'; }
mode='' legacy_trash=0
for arg in "$@"; do
  case $arg in
    --manual|--auto) [[ -z $mode ]] || { usage >&2; exit 2; }; mode=${arg#--};;
    --trash-originals) legacy_trash=1;; # Совместимость с предыдущей версией.
    -h|--help) usage; exit;; *) usage >&2; exit 2;;
  esac
done
mode=${mode:-auto}
[[ $mode == auto || $legacy_trash == 0 ]] || { usage >&2; exit 2; }
if [[ $mode == manual && -e $PLIST ]]; then
  echo 'Уже установлен агент. Для обновления: ./install.sh --auto. Для перехода на ручной режим сначала выполните ./uninstall.sh.' >&2; exit 1
fi
for cmd in HandBrakeCLI ffprobe; do command -v "$cmd" >/dev/null || { echo "Нет $cmd: brew install handbrake ffmpeg" >&2; exit 1; }; done
mkdir -p "$BIN"
install -m 755 "$HERE/less_size" "$BIN/less_size"
if [[ $mode == manual ]]; then printf 'Установлен %s/less_size. Агент и настройки macOS не изменялись.\n' "$BIN"; exit 0; fi

mkdir -p "$REC" "$STATE" "$LOGS" "$AGENTS"
install -m 755 "$HERE/watch_recordings.sh" "$BIN/watch_recordings.sh"
tmp=$(mktemp "$AGENTS/.$LABEL.XXXXXXXX"); backup_tmp=''
trap 'rm -f -- "$tmp"; [[ -z $backup_tmp ]] || rm -f -- "$backup_tmp"' EXIT
# plutil экранирует пути, в том числе имена с & и пробелами.
plutil -create xml1 "$tmp"
plutil -insert Label -string "$LABEL" "$tmp"
plutil -insert ProgramArguments -xml '<array/>' "$tmp"
plutil -insert ProgramArguments.0 -string "$BIN/watch_recordings.sh" "$tmp"
plutil -insert RunAtLoad -bool YES "$tmp"
plutil -insert WatchPaths -xml '<array/>' "$tmp"
plutil -insert WatchPaths.0 -string "$REC" "$tmp"
# WatchPaths может пропустить событие, например пока кодируется другая запись.
plutil -insert StartInterval -integer 120 "$tmp"
plutil -insert EnvironmentVariables -xml '<dict/>' "$tmp"
plutil -insert EnvironmentVariables.LESS_SIZE_KEEP -string 0 "$tmp"
plutil -insert StandardOutPath -string "$LOGS/agent.log" "$tmp"
plutil -insert StandardErrorPath -string "$LOGS/agent.log" "$tmp"
plutil -lint -s "$tmp"
if launchctl print "$DOMAIN/$LABEL" >/dev/null 2>&1; then launchctl bootout "$DOMAIN/$LABEL"; fi
mv -f "$tmp" "$PLIST"
launchctl bootstrap "$DOMAIN" "$PLIST"

backup="$STATE/capture-location.before"
if [[ ! -e $backup ]]; then
  # Сохраняем и отсутствие ключа. При обновлении старой версии прежний путь неизвестен:
  # если сейчас уже стоит ~/Recordings, при удалении оставляем его как есть.
  if prev=$(defaults read com.apple.screencapture location 2>/dev/null); then before="set:$prev"; else before=unset; fi
  backup_tmp=$(mktemp "$STATE/.capture.XXXXXXXX")
  printf '%s\n' "$before" > "$backup_tmp"; mv "$backup_tmp" "$backup"; backup_tmp=''
  if [[ $before != "set:$REC" ]]; then
    if ! defaults write com.apple.screencapture location -string "$REC"; then
      rm -f "$backup"; echo 'Агент установлен, но изменить папку снимков и записей не удалось.' >&2; exit 1
    fi
    killall SystemUIServer 2>/dev/null || true
  fi
fi
printf 'Агент следит за %s. Текущая папка снимков и записей: %s\n' "$REC" "$(defaults read com.apple.screencapture location 2>/dev/null || echo 'по умолчанию')"
echo 'После успешного сжатия и сохранения MP4 оригинал перемещается в Корзину.'
