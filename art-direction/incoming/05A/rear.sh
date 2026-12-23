set -e
tmp=$(mktemp -d)
for k in {1..8};do
convert walk/{Sword-Recruit,Sword-Captain}.png -crop 48x48+$((48*k))+96 +repage +append -background '#393549' -alpha remove -scale 600% "$tmp/$k.png"
done
convert -delay 12 "$tmp"/{1..8}.png -loop 0 SCYLD-05A-Rear.gif
rm -r "$tmp"
