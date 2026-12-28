#!/usr/bin/env bash
# Renders, with headless Chrome and ffmpeg:
#   hero.png    1440x720 from hero.html, the listing's hero image
#   square.png  1000x1000 from square.html, e.g. the payment provider's product image
#   cover.png   500x500 from square.png, the store's Cover Image (must be 500x500, under 300 KB);
#               cover.jpg and cover.gif are fallbacks if the store refuses the PNG
# Usage: hero.sh [folder with the html files and screenshots/]   (default: store/ of the repo this sits in)
set -eu
DIR="${1:-$(dirname "$0")/../../store}"
cd "$DIR"
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
render() {
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --window-size="$2" --screenshot="$PWD/$1.png" "file://$PWD/$1.html" 2>/dev/null
  echo "$PWD/$1.png"
}
render hero 1440,720
render square 1000,1000
ffmpeg -v error -y -i square.png -vf scale=500:500:flags=lanczos -q:v 2 cover.jpg
# The store has refused JPG and PNG covers for some developers and taken a GIF: make both to try.
ffmpeg -v error -y -i square.png -vf scale=500:500:flags=lanczos cover.png
ffmpeg -v error -y -i square.png -vf "scale=500:500:flags=lanczos,split[a][b];[a]palettegen=max_colors=256[p];[b][p]paletteuse=dither=sierra2_4a" cover.gif
# Every image with its size, against the limits: cover 300 KB, screen images 150 KB.
for f in hero.png square.png cover.png cover.jpg cover.gif screenshots/*.png; do [ -f "$f" ] && echo "$f $(($(stat -f %z "$f") / 1024)) KB"; done
