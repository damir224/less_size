#!/bin/bash
set -euo pipefail
ROOT=$(cd -- "$(dirname -- "$0")/.." && pwd)
TMP=$(mktemp -d); trap 'rm -rf -- "$TMP"' EXIT
export HOME="$TMP/home" LESS_SIZE_KEEP=1 LESS_SIZE_HEIGHT=1080 LESS_SIZE_QUALITY=22 LESS_SIZE_WATCH=0
mkdir "$HOME"
ffmpeg -nostdin -v error -f lavfi -i 'testsrc2=size=320x180:rate=24' \
  -f lavfi -i 'sine=frequency=400' -f lavfi -i 'sine=frequency=800' \
  -map 0:v -map 1:a -map 2:a -t 1 -c:v mjpeg -threads:v 2 -q:v 3 -c:a pcm_s16le "$TMP/две дорожки.mov"
ffmpeg -nostdin -v error -i "$TMP/две дорожки.mov" -map 0:v -c copy "$TMP/без звука.mov"
touch -t 202001010000 "$TMP/две дорожки.mov" "$TMP/без звука.mov"
"$ROOT/less_size" "$TMP/две дорожки.mov" "$TMP/без звука.mov"
tracks() { ffprobe -v error -select_streams a -show_entries stream=codec_type -of csv=p=0 "$1" | awk '$0=="audio"{n++} END{print n+0}'; }
[[ $(tracks "$TMP/две дорожки.mp4") == 2 && $(tracks "$TMP/без звука.mp4") == 0 ]]
[[ -s $TMP/две\ дорожки.mov && -s $TMP/без\ звука.mov ]]
echo 'HandBrake сохранил оба варианта звука и оба оригинала.'
