set -e
font=DejaVu-Sans
args=()
for n in Spear-Watch Captain Beorn Osric Clan-Sword-Guard Wenna Hrefna Brand Halvar Garmund; do
 args+=( '(' -size 265x143 xc:'#191d2c' -font DejaVu-Serif -fill '#ffddaa' -gravity West -pointsize 24 -annotate +20+0 "${n//-/ }" ')' )
 for row in 0 1 2 3; do args+=( '(' sheets/$n.png -gravity northwest -crop 48x48+0+$((row*48)) +repage -scale 300% -gravity center -background '#32364a' -extent 180x144 ')' ); done
done
montage "${args[@]}" -tile 5x -geometry +1+1 -background '#141624' /tmp/grid04.png
convert -size 995x92 xc:'#141624' -fill '#e9ba78' -font $font -pointsize 20 -annotate +24+54 'SCYLD    /    04G' -annotate +331+54 'Front' -annotate +510+54 'Right' -annotate +694+54 'Back' -annotate +884+54 'Left' /tmp/grid04.png -append +repage SCYLD-Turns.png
