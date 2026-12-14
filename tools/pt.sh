#!/bin/bash
# The cheapest playtest (README, "Playtesting"). Start the game once:
#   lovec . --playtest-dir <folder> --chapter <1-5> &
# then each turn:  tools/pt.sh <folder> "<commands>"
# It sends the commands, waits for the game's next numbered answer, and prints it with the map rows taken out
# (a tester asks for the map with "state" when it wants it). Turn on "brief" first to get only what changed.
D="$1"; shift
last=$(head -1 "$D/playtest_out.txt" 2>/dev/null | awk '{print $2}'); last=${last:--1}
printf '%s\n' "$1" > "$D/playtest_in.txt"
for i in $(seq 1 240); do
  n=$(head -1 "$D/playtest_out.txt" 2>/dev/null | awk '{print $2}')
  [ -n "$n" ] && [ "$n" -gt "$last" ] && break; sleep 0.25
done
grep -v '^  |' "$D/playtest_out.txt" | grep -v '^Other ground' | grep -v '^SEQ'
