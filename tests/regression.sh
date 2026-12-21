#!/bin/bash
# Проверки на macOS. Ничего не меняем в настоящем HOME, LaunchAgent или Корзине.
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d); WORKER=''
trap 'if [[ -n $WORKER ]]; then touch "$TMP/gate.go"; wait "$WORKER" || :; fi; rm -rf -- "$TMP"' EXIT
trap 'echo "Провал теста, строка $LINENO" >&2' ERR
export HOME="$TMP/home & test" PATH="$TMP/bin:$PATH"
export CALLS="$TMP/encodes" TRASHED="$TMP/trashed" GATE="$TMP/gate"
export CAPTURE="$TMP/capture-location" LOADED="$TMP/service" SYSTEM_CALLS="$TMP/system"
mkdir -p "$HOME" "$TMP/bin"; touch "$CALLS" "$TRASHED" "$SYSTEM_CALLS"
cat > "$TMP/bin/HandBrakeCLI" <<'STUB'
#!/bin/bash
set -eu
all=0
while (( $# )); do
  case $1 in -i) src=$2; shift;; -o) out=$2; shift;; --all-audio) all=1;; esac; shift
done
[[ $all == 1 ]]; printf '.\n' >> "$CALLS"
case ${FAKE_ENCODE:-ok} in
  grow) cp "$src" "$out"; exit;;
  mutate) printf x >> "$src";;
  collide) printf 'external file' > "${src%.*}.mp4";;
  pause) touch "$GATE.ready"; for ((i=0;i<100;i++)); do [[ ! -e $GATE.go ]] || break; /bin/sleep 0.05; done; [[ -e $GATE.go ]];;
  fail) echo 'test encoder failed' >&2; exit 1;;
esac
printf 'fake mp4\n' > "$out"
STUB
cat > "$TMP/bin/ffprobe" <<'STUB'
#!/bin/bash
for f; do :; done
[[ -s $f ]] || exit 1
printf 'codec_type=video\ncodec_type=audio\n'
[[ $f != *.mov && ${FAKE_PROBE:-ok} == lost-audio ]] || printf 'codec_type=audio\n'
if [[ $f != *.mov && ${FAKE_PROBE:-ok} == short ]]; then echo duration=9.4; else echo duration=10.0; fi
STUB
cat > "$TMP/bin/link" <<'STUB'
#!/bin/bash
case ${FAKE_LINK:-ok} in fail) exit 1;; pretend) exit 0;; esac
exec /bin/link "$@"
STUB
cat > "$TMP/bin/trash" <<'STUB'
#!/bin/bash
set -eu
printf '%s\n' "$1" >> "$TRASHED"
[[ -s ${1%.*}.mp4 ]]
[[ ${FAKE_TRASH:-ok} != fail ]] || exit 1
mv "$1" "$TRASHED.mov"
STUB
cat > "$TMP/bin/sleep" <<'STUB'
#!/bin/bash
if [[ -n ${UNSTABLE:-} ]]; then touch "$UNSTABLE"; else exec /bin/sleep "$@"; fi
STUB
cat > "$TMP/bin/launchctl" <<'STUB'
#!/bin/bash
set -eu
printf '%s\n' "$*" >> "$SYSTEM_CALLS"
case $1 in print)
  [[ ${FAKE_LAUNCHCTL:-ok} != fail ]] || exit 1
  [[ -f $LOADED ]] || { echo 'Could not find service "com.user.less_size" in domain for user gui' >&2; exit 1; };;
  bootstrap) [[ -s $3 ]]; touch "$LOADED";; bootout) rm "$LOADED";; *) exit 99;; esac
STUB
cat > "$TMP/bin/defaults" <<'STUB'
#!/bin/bash
set -eu
printf '%s\n' "$*" >> "$SYSTEM_CALLS"
[[ $2 == com.apple.screencapture && $3 == location ]]
case $1 in read) [[ -f $CAPTURE ]] && cat "$CAPTURE";; write) [[ $4 == -string ]]; printf '%s' "$5" > "$CAPTURE";; delete) rm "$CAPTURE";; *) exit 99;; esac
STUB
cat > "$TMP/bin/killall" <<'STUB'
#!/bin/bash
printf 'killall %s\n' "$*" >> "$SYSTEM_CALLS"
STUB
chmod +x "$TMP/bin/"*
unset LESS_SIZE_KEEP LESS_SIZE_HEIGHT LESS_SIZE_QUALITY LESS_SIZE_WATCH
CLI="$ROOT/less_size" WATCHER="$ROOT/watch_recordings.sh"
fail() { printf 'Ошибка теста: %s\n' "$*" >&2; exit 1; }
new_mov() { printf '%1024s\n' 'fake mov' > "$1"; touch -t 202001010000 "$1"; }
rejected() { local code=0; "$@" || code=$?; [[ $code != 0 ]] || fail "команда должна вернуть ошибку: $*"; }
retained() { [[ -s $1 && ! -e ${1%.*}.mp4 && ! -s $TRASHED ]] || fail "оригинал должен остаться без MP4: $1"; }

check_status() {
  local json; json=$("$CLI" status)
  printf '%s' "$json" | /usr/bin/perl -MJSON::PP -MEncode=decode -e '
    local $/; my $status = decode_json(<STDIN>);
    die "wrong status: " . encode_json($status) unless $status->{auto} eq $ARGV[0]
      && !!$status->{active} == $ARGV[1]
      && (defined($status->{lastSuccess}) ? $status->{lastSuccess}{name} eq decode("UTF-8", $ARGV[2])
        && $status->{lastSuccess}{beforeBytes} == 1025 && $status->{lastSuccess}{afterBytes} == 9
        && $status->{lastSuccess}{finishedAt} =~ /Z$/ : $ARGV[2] eq "");
  ' "$@"
}
check_status off 0 ''
[[ ! -e "$HOME/Library/Application Support/less_size" ]]
FAKE_LAUNCHCTL=fail check_status unknown 0 ''
f="$TMP/default.mov"; new_mov "$f"; "$CLI" "$f"
[[ ! -e $f && -s ${f%.*}.mp4 && $(cat "$TRASHED") == */default.mov ]]
: > "$TRASHED"
f="$TMP/keep.mov"; new_mov "$f"; LESS_SIZE_KEEP=1 "$CLI" "$f"
[[ -s $f && -s ${f%.*}.mp4 && ! -s $TRASHED ]]
check_status off 0 keep.mp4
f="$TMP/обзор: \"экран\".mov"; new_mov "$f"; LESS_SIZE_KEEP=1 "$CLI" "$f"
check_status off 0 'обзор: "экран".mp4'
f="$TMP/status-trash-fail.mov"; new_mov "$f"
rejected env FAKE_TRASH=fail "$CLI" "$f"
check_status off 0 'обзор: "экран".mp4'
: > "$TRASHED"


# До публикации ни одна ошибка не должна вызывать trash — даже в пакетном режиме.
for mode in fail pretend; do
  f="$TMP/publish $mode.mov"; new_mov "$f"
  rejected env FAKE_LINK=$mode "$CLI" "$f" "$TMP/keep.mov"; retained "$f"
done
for mode in lost-audio short; do
  f="$TMP/$mode.mov"; new_mov "$f"
  rejected env FAKE_PROBE=$mode "$CLI" "$f"; retained "$f"
done
f="$TMP/changed.mov"; new_mov "$f"
rejected env FAKE_ENCODE=mutate "$CLI" "$f"; retained "$f"
f="$TMP/collide.mov"; new_mov "$f"
rejected env FAKE_ENCODE=collide "$CLI" "$f"
[[ -s $f && $(cat "${f%.*}.mp4") == 'external file' && ! -s $TRASHED ]]
rejected "$CLI" "$TMP/absent.mov" "$TMP/keep.mov"

REC="$HOME/Recordings"; mkdir "$REC"
"$WATCHER"; [[ -z $(ls -A "$REC") ]] || fail 'пустой проход создал файлы в наблюдаемой папке'
f="$REC/unfinished.MOV"; new_mov "$f"; touch "$f"; : > "$CALLS"
rejected env UNSTABLE="$f" "$WATCHER"; [[ ! -s $CALLS ]]; retained "$f"
rm "$f"
f="$REC/no-gain.mov"; new_mov "$f"
FAKE_ENCODE=grow "$WATCHER"; FAKE_ENCODE=grow "$WATCHER"
[[ $(wc -l < "$CALLS") -eq 1 ]]; retained "$f"
printf x >> "$f"; touch -t 202001010000 "$f"; FAKE_ENCODE=grow "$WATCHER"; [[ $(wc -l < "$CALLS") -eq 2 ]]; rm "$f"
f="$REC/failed.mov"; new_mov "$f"; : > "$CALLS"
rejected env FAKE_ENCODE=fail "$WATCHER"; FAKE_ENCODE=fail "$WATCHER"
[[ $(wc -l < "$CALLS") -eq 1 ]]; retained "$f"; rm "$f"

f="$REC/concurrent.mov"; new_mov "$f"; : > "$CALLS"
FAKE_ENCODE=pause "$CLI" "$f" & WORKER=$!
for ((i=0;i<100;i++)); do [[ ! -e $GATE.ready ]] || break; /bin/sleep 0.05; done
[[ -f $GATE.ready ]] || fail 'первый запуск не вошёл в кодировщик'
check_status off 1 'обзор: "экран".mp4'
rejected "$WATCHER"; [[ $(wc -l < "$CALLS") -eq 1 ]]
touch "$GATE.go"; wait "$WORKER"; WORKER=''
[[ ! -e $f && -s ${f%.*}.mp4 ]]
state="$HOME/Library/Application Support/less_size"
touch "$state/activity/job.stale"
check_status off 0 concurrent.mp4
touch "$LOADED"; check_status on 0 concurrent.mp4; rm "$LOADED"
cp "$state/last-success.json" "$TMP/valid-status.json"
printf '%s' '{invalid' > "$state/last-success.json"
rejected "$CLI" status
mv "$TMP/valid-status.json" "$state/last-success.json"

: > "$TRASHED"
f="$REC/agent-success.mov"; new_mov "$f"; "$WATCHER"
[[ ! -e $f && -s ${f%.*}.mp4 && $(cat "$TRASHED") == */agent-success.mov ]]
: > "$TRASHED"

f="$TMP/with \"quotes\".mov"; new_mov "$f"
"$CLI" "$f"
[[ ! -e $f && -s ${f%.*}.mp4 && $(cat "$TRASHED") == *'/with "quotes".mov' ]]
f="$TMP/trash denied.mov"; new_mov "$f"
rejected env FAKE_TRASH=fail "$CLI" "$f"
[[ -s $f && -s ${f%.*}.mp4 ]]
[[ -z $(find "$TMP" -type d -name '.less_size.*' -print) ]]

a="$ROOT/install.sh" u="$ROOT/uninstall.sh"
p="$HOME/Library/LaunchAgents/com.user.less_size.plist"
: > "$SYSTEM_CALLS"; "$a" --manual; [[ ! -s $SYSTEM_CALLS && ! -e $p ]]
"$u"; [[ ! -e $HOME/.local/bin/less_size && ! -e $CAPTURE ]]
printf '%s' "$HOME/My Screenshots" > "$CAPTURE"
"$a"
[[ $(cat "$CAPTURE") == "$REC" && -e $LOADED ]]
[[ $(plutil -extract EnvironmentVariables.LESS_SIZE_KEEP raw "$p") == 0 ]]
[[ $(plutil -extract WatchPaths.0 raw "$p") == "$REC" ]]
[[ $(plutil -extract StandardErrorPath raw "$p") == "$HOME/Library/Logs/less_size/agent.log" ]]
"$a" --auto --trash-originals
[[ $(plutil -extract EnvironmentVariables.LESS_SIZE_KEEP raw "$p") == 0 ]]
"$u"; [[ $(cat "$CAPTURE") == "$HOME/My Screenshots" && ! -e $LOADED ]]
"$a" --auto; printf '%s' "$HOME/User Changed" > "$CAPTURE"
"$a" --auto; [[ $(cat "$CAPTURE") == "$HOME/User Changed" ]]
"$u"; [[ $(cat "$CAPTURE") == "$HOME/User Changed" ]]
rm "$CAPTURE"; "$a" --auto; "$u"; [[ ! -e $CAPTURE ]]
echo 'Регрессионные проверки пройдены.'
