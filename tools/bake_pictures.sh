#!/bin/bash
# Makes world/ui/pictures.res again: photographs every little picture the menus use
# (see world/ui/ui_pictures.gd). Opens game windows for a few minutes.
#   GODOT=/path/to/godot bash tools/bake_pictures.sh [folder]      (GODOT_ARGS="--position 6000,40" keeps the windows out of sight)
#   ONLY=cat:,class: ... bash tools/bake_pictures.sh      just the pictures whose names start like that; the rest stay
cd "$(dirname "$0")/.."
OUT=${1:-$(mktemp -d)}
mkdir -p "$OUT"
DIR=$(cygpath -m "$OUT" 2>/dev/null || echo "$OUT")
play() { timeout 400 "$GODOT" --path . --resolution 2560x1600 $GODOT_ARGS -- --fresh --bake="$DIR" "$@" > /dev/null 2>&1; echo "$(ls "$OUT" | wc -l) pictures after $*"; }
if [ -n "$ONLY" ]; then
	play --bake-all --bake-only="$ONLY"
	"$GODOT" --headless --path . res://tools/pack_pictures.tscn -- "$DIR" --merge
	exit
fi
play --bake-all
play --menutaptest
play --schooltest
play --racetest
play --creatortest
play --wave1test
play --hairtest --skip-creator
play --kittycorntest --skip-creator
for v in "--wardrobe --allitems" "--wardrobe" --settings --emotewheel --worldmap --ridepicker --teacher --racegate "--racegate-tab=1" 	"--racecard=home_meadow" "--creator --creator-tab=0" "--creator --creator-tab=1" "--creator --creator-tab=2" "--creator --creator-tab=3" 	"--creator --welcome" "--racepodium=home_meadow" "--racecup=3" "--race=beach_bay" "--race=snowy_peaks" "--race=wizards_tower" 	"--school=stop_go" "--school=copy_teacher" "--school=color_dash"; do
	play $v --frames=240 --shot="$DIR/last.png"
done
rm -f "$OUT/last.png"
"$GODOT" --headless --path . res://tools/pack_pictures.tscn -- "$DIR"
