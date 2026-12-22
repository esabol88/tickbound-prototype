set -e
tmp=$(mktemp -d)
for r in 0 1; do
for k in {0..9}; do
convert sheets/{Captain,Beorn,Clan-Sword-Guard,Halvar}.png -crop 96x64+$((96*k))+$((64*r)) +repage -background '#413d51' -alpha remove miff:- | montage - -tile 2x2 -geometry +0+0 -background '#413d51' miff:- | convert - -scale 300% "$tmp/$r$k.png"
done
done
frames=()
for r in 0 1; do for k in 0 0 0 1 2 3 3 4 5 6 6 7 8 9 9 9 9 9 9 9;do frames+=("$tmp/$r$k.png");done;done
convert -delay 8 "${frames[@]}" -loop 0 Blade-Review.gif
rm -r "$tmp"
