#!/bin/sh
# Pictures of the menus without Roblox: runs the real client in tests/sim, exports the ScreenGuis, draws them in Chrome.
#   build/ui/shoot.sh                     all screens at 1920x1080 to out/ui-<name>.png
#   build/ui/shoot.sh phone-home hud      only these (names: see `save(` in export.luau)
#   SIZE=1280x720 SUFFIX=-720 OUT=/tmp/x build/ui/shoot.sh
#   TEXT=1                                letters as large as in CSS, the worst case for overflow
set -e
cd "$(dirname "$0")/../.."
export PATH=/home/user/tools/bin:$PATH
SIZE=${SIZE:-1920x1080}
FONTS=$HOME/.cache/eurofunk-ui/package/files
if [ ! -d "$FONTS" ]; then
	mkdir -p "$HOME/.cache/eurofunk-ui"
	(cd "$HOME/.cache/eurofunk-ui" && npm pack --silent @fontsource/titillium-web@6.0.0 >/dev/null && tar xzf ./*.tgz)
fi
PAGES=$(mktemp -d)
trap 'rm -rf "$PAGES"' EXIT
OUT=${OUT:-out}
mkdir -p "$OUT"
lune run build/ui/export.luau "$PAGES" "$FONTS" "$SIZE" "$@"
node build/ui/shot.mjs "$PAGES" "$(realpath "$OUT")" "$SIZE" "$SUFFIX"
