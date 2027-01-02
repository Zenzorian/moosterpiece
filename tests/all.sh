#!/bin/sh
# Every test that needs no window, three at a time. A test fails with its exit code, with a script error, which alone does not change
# that code, or when it does not come to its last line.  sh tests/all.sh   other binary: GODOT=... sh tests/all.sh
cd "$(dirname "$0")/.." || exit 1
export GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
export LOGS="$(mktemp -d)"
"$GODOT" --headless --import >"$LOGS/import.log" 2>&1 || { cat "$LOGS/import.log"; exit 1; }
printf '%s\n' "herd 0 1" "herd 2 4" "herd 3" "noon day" "noon 10 15" "noon 20" petting petting_cat names "cat_day ways" "cat_day milk" "cat_day day 1" "cat_day day 2" language moves rig automation menu controls milking figure check \
    upgrades sound saves settings render_scale daylight cats house evening truck gauges lesson guide painter beds feeding story letter book summer | xargs -P 3 -I{} sh -c '
    set -- $1
    log="$LOGS/$(echo "$*" | tr " " _).log"
    name=$1
    shift
    # A hanging test ends by itself after so many frames.
    "$GODOT" --headless --fixed-fps 60 --quit-after 100000 -s "res://tests/$name.gd" -- "$@" >"$log" 2>&1
    code=$?
    if [ $code = 0 ] && ! grep -q "SCRIPT ERROR\|Parse Error" "$log" && grep -q "Failures: 0\|checks: OK" "$log"; then echo "ok    $name $*"
    else
        echo "FAIL  $name $*  exit $code, $log"
        grep "FAIL\|SCRIPT ERROR\|Parse Error" "$log" | head -5
        exit 1
    fi' _ {} && echo "All tests passed"
