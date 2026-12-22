set -e
args=()
for cell in '0+0' '576+0' '96+48' '288+48' '144+96'; do for n in Wenna Hrefna Brand Halvar Garmund; do args+=( '(' $n.png -crop 48x48+$cell +repage ')' ); done; done
montage "${args[@]}" -geometry +1+1 -tile 5x -background '#454154' Native.png
convert Native.png -scale 300% Proof.png
