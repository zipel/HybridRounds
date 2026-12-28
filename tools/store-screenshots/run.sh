#!/usr/bin/env bash
# Shows the screens for the store screenshots in the Connect IQ simulator (fenix 8 47mm).
#
# It builds a throwaway copy of the field (its own app id and .prg name, so the real one's storage and
# settings are untouched) that shows ShotView.mc. Set Data Fields > Layout > 1 Field in the simulator.
# Three screens take turns, 12 s each; each prints "SHOT <n> <name>" to capture with File > Save Screen
# Capture. The settings menu opens with Settings > Trigger App Settings. BUILD_ONLY=1 only builds.
#
# Usage: tools/store-screenshots/run.sh         runs until stopped, best in the background
#        tools/store-screenshots/run.sh stop
set -eu
cd "$(dirname "$0")/../.."
REPO="$PWD"
TMP="${TMPDIR:-/tmp}"
WORK="${TMP%/}/hybridrounds-screenshots"
DEVICE=fenix847mm
SDK="${CONNECTIQ_HOME:-$(head -n 1 "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg")}"
SDK="${SDK%/}"

if [ "${1:-}" = stop ]; then
  pkill -f "MonkeyDoDeu[x] -f Screenshots.prg" && echo stopped || echo "not running"
  exit 0
fi

mkdir -p "$WORK/app"
cd "$WORK"
if [ ! -f key.der ]; then
  openssl genrsa -out key.pem 4096 2>/dev/null
  openssl pkcs8 -topk8 -inform PEM -outform DER -in key.pem -out key.der -nocrypt
fi
rsync -a --delete "$REPO/resources/" resources/
[ -d "$REPO/personality" ] && rsync -a --delete "$REPO/personality/" personality/
rsync -a --delete --exclude Tests.mc "$REPO/source/" app/
cp "$REPO/tools/store-screenshots/ShotView.mc" app/
sed 's/id="a1d50b67affc404b817530667832b5c3"/id="3f6b1c9a7e2d4a58b0c4d6e8f1a2b3c4"/' "$REPO/manifest.xml" > manifest.xml
! grep -q a1d50b67affc404b817530667832b5c3 manifest.xml
sed -e 's/^base.sourcePath = .*/base.sourcePath = app/' -e 's/^base.excludeAnnotations = .*/base.excludeAnnotations = nodemo/' \
  "$REPO/monkey.jungle" > monkey.jungle
# The view's state can be set, and it draws as in Field 2 on black.
sed -i '' -E -e 's/private var (_[A-Za-z]+)/var \1/' -e 's/getBackgroundColor\(\)/Graphics.COLOR_BLACK/' \
  -e 's/getObscurityFlags\(\)/0/' app/HybridRoundsView.mc
sed -i '' -e 's/new HybridRoundsView(true)/new ShotView()/' -e 's/ as HybridRoundsView?//' app/HybridRoundsApp.mc

rm -f Screenshots.prg
"$SDK/bin/monkeyc" -f monkey.jungle -y key.der -d "$DEVICE" -o Screenshots.prg 2>&1 | grep -E 'ERROR|BUILD'
[ -z "${BUILD_ONLY:-}" ] || exit 0
other="$(pgrep -fl "MonkeyDoDeu[x]" || true)"
[ -z "$other" ] || { echo "another app is running in the simulator: $other" >&2; exit 1; }
if ! pgrep -f "ConnectIQ.app/Contents/MacOS/simulator" >/dev/null; then
  "$SDK/bin/connectiq"
  sleep 5
fi
exec "$SDK/bin/monkeydo" Screenshots.prg "$DEVICE"
