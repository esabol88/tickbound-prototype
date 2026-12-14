#!/bin/bash
# Cheap playtests (README, "Playtesting"). Everything lands in playtests/ (not in git).
#
#   tools/playtest.sh transcript <1-5|all>
#       Replays that chapter of tests/prologue_route.txt (or the whole prologue) and writes what a player saw and
#       did to playtests/transcript-<n>.txt. No tokens: hand the file to one reader (the playtest-reader agent).
#   tools/playtest.sh replay <route file> <1-5>
#       Replays a tester's own route (the playtest-chooser agent writes one from a transcript) and writes
#       playtests/replay-<n>.txt: PASS or FAIL, and what happened.
#   tools/playtest.sh live <1-5>
#       Starts the game at that chapter for an interactive tester (the playtest-player agent), listening in
#       playtests/live-<n>/. Send it commands with tools/pt.sh playtests/live-<n> "<commands>".
cd "$(dirname "$0")/.." || exit 1
LOVE="${LOVE:-/c/Program Files/LOVE/lovec.exe}"
mkdir -p playtests
ROMAN=(x I II III IV V)
section() { # the lines of one chapter of the written route
  awk -v want="# ${ROMAN[$1]}." -v stop="# ${ROMAN[$(( $1 + 1 ))]:-ZZZ}." '
    index($0, want) == 1 { on = 1 } index($0, stop) == 1 { on = 0 } on' tests/prologue_route.txt
}
run() { # route file, chapter, transcript file
  timeout 300 "$LOVE" . --route "$1" --chapter "$2" --transcript "$3" 2>&1 | grep '^ROUTE'
}
case "$1" in
  transcript)
    if [ "$2" = all ]; then run tests/prologue_route.txt 1 playtests/transcript-all.txt; echo "playtests/transcript-all.txt"
    else section "$2" > "playtests/route-$2.txt"; run "playtests/route-$2.txt" "$2" "playtests/transcript-$2.txt"
      echo "playtests/transcript-$2.txt"; fi ;;
  replay)
    run "$2" "$3" "playtests/replay-$3.txt"; echo "playtests/replay-$3.txt" ;;
  live)
    D="playtests/live-$2"; rm -rf "$D"; mkdir -p "$D"
    "$LOVE" . --playtest-dir "$(pwd)/$D" --chapter "$2" > /dev/null 2>&1 &
    echo "pid $! listening in $D" ;;
  *) sed -n '2,13p' "$0" ;;
esac
