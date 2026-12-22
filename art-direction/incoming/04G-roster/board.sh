set -e
names=(Wenna Hrefna Brand Halvar Garmund)
old=(Osric Captain Clan-Sword-Guard Beorn Spear-Watch)
font=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf
ser=/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf
bg=../../../art/painted/Scenes
convert -size 1200x920 xc:'#111420' -font "$ser" -pointsize 40 -fill '#f5dfbb' -annotate +46+64 'SCYLD    /    The winter roster' -font "$font" -pointsize 17 -fill '#c8bbab' -annotate +957+57 '04G     •     48 × 48' -fill '#252735' -draw 'rectangle 33,121 1167,343 rectangle 33,409 1167,631' -fill '#efbf77' -annotate +46+107 '01    /    APPROVED STANCES' -annotate +46+395 '02    /    NEW CANDIDATES' -annotate +46+683 '03    /    KEEP HALL     •     2×' /tmp/board.png
for j in 0 1; do
 args=()
 for i in {0..4}; do
 n=${names[i]}; p=$n.png
 if ((j==0)); then n=${old[i]}; p=../04G-study/$n-48.png; fi
 args+=( '(' "$p" -scale 400% ')' -geometry +$((54+i*225))+$((124+j*288)) -composite '(' -size 220x27 xc:none -gravity center -fill '#eee3ce' -font "$font" -pointsize 18 -annotate +0+0 "${n//-/ }" ')' -gravity northwest -geometry +$((40+i*225))+$((315+j*288)) -composite )
 done
 convert /tmp/board.png "${args[@]}" /tmp/board.png
done
convert "$bg/keep_hall/base_sound.png" -crop 1134x188+1475+342 +repage /tmp/hall.png
args=()
i=0
for p in ../04G-study/{Captain,Osric}-48.png Wenna.png Hrefna.png ../04G-study/Beorn-48.png Brand.png Halvar.png Garmund.png ../04G-study/{Spear-Watch,Clan-Sword-Guard}-48.png; do
 x=$((14+i*112)); args+=( -fill '#09091ab0' -draw "ellipse $((x+48)),143 31,6 0,360" '(' "$p" -scale 200% ')' -geometry +$x+50 -composite ); i=$((i+1))
done
convert /tmp/hall.png "${args[@]}" /tmp/hall.png
convert /tmp/board.png /tmp/hall.png -geometry +33+700 -composite Board.png
montage ../04G-study/{Osric,Captain,Clan-Sword-Guard,Beorn,Spear-Watch}-48.png {Wenna,Hrefna,Brand,Halvar,Garmund}.png -background '#313345' -geometry +4+3 -tile 5x2 Native.png
