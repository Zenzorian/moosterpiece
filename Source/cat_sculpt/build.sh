# The high model of the ginger cat out of 60 views of the Tripo model, about four minutes: sh Source/cat_sculpt/build.sh <cat_refs> <out.blend>
# <cat_refs> is the folder both archives, cat_refs_color.zip and cat_refs_normals.zip, unpack to. They are not in git.
set -e
export REFS="$1" WORK="$(mktemp -d)"
OUT="$2" HERE="$(cd "$(dirname "$0")" && pwd)" BLENDER="${BLENDER:-/Applications/Blender.app/Contents/MacOS/Blender}"
run(){ s="$1"; shift; "$BLENDER" -b --factory-startup --python-exit-code 1 -P "$HERE/$s.py" -- "$@" | grep "SEE\|Error" ; }
cd "$WORK"
run views
run hull
# voxel, rounds, how much the best view counts, how much the outline holds
run refine hull.npz a.npz 4 8 3 .02
run refine a.npz b.npz 2 4 5 .02
run refine b.npz c.npz 1.25 4 10 .15
run refine c.npz d.npz .95 2 14 .15
run score d.npz 6
run neutral d.npz e.npz .95
run clean e.npz f.npz .95
run blend f.npz "$OUT"
rm -r "$WORK"
