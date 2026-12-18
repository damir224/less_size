#!/bin/bash
set -eu
LABEL=com.user.less_size; SERVICE="gui/$(id -u)/$LABEL"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"; BIN="$HOME/.local/bin"
backup="$HOME/Library/Application Support/less_size/capture-location.before"
if launchctl print "$SERVICE" >/dev/null 2>&1; then launchctl bootout "$SERVICE"; fi
rm -f -- "$PLIST" "$BIN/less_size" "$BIN/watch_recordings.sh"
if [[ -f $backup ]]; then
  before=$(cat "$backup")
  if [[ $(defaults read com.apple.screencapture location 2>/dev/null || :) == "$HOME/Recordings" ]]; then
    case $before in
      "set:$HOME/Recordings") :;;
      set:*|unset)
        if [[ $before == unset ]]; then defaults delete com.apple.screencapture location
        else defaults write com.apple.screencapture location -string "${before#set:}"; fi
        killall SystemUIServer 2>/dev/null || true
        echo 'Прежняя папка снимков и записей восстановлена.';;
      *) echo 'Неизвестный формат сохранённой настройки; оставляю её для ручной проверки.' >&2; exit 1;;
    esac
  else echo 'Папка снимков и записей была изменена пользователем; оставлена как есть.'; fi
  rm -f -- "$backup"
fi
echo 'Less Size выключен. Записи, журнал и кэш обработки не удалялись.'
