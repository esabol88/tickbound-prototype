set -e
mkdir -p /tmp/Bframes
convert ../../../art/painted/Scenes/town_square/base_sound.png -crop 960x350+1650+245 +repage -gravity north -background '#111420' -splice 0x46 /tmp/scene.png
b=(0 0 1 2 3 4 4 4 4 5 6 7)
for i in {0..59}; do
 j=0; args=(); label='IDLE   /   8 FPS'; row=0; y=63
 for n in Wenna Hrefna Brand Halvar Garmund; do
 k=$(((i+3*j)%16))
 if ((i>=16 && i<48)); then k=$(((i-16)%8)); row=48; label='MARCH   /   8 FPS'; y=$((63+(i-16)*4)); fi
 if ((i>=48)); then k=${b[i-48]}; row=96; label='BRACE   /   6 FPS'; y=187; fi
 args+=( -fill '#07081990' -draw "ellipse $((96+192*j)),$((y+188)) 57,10 0,360" '(' $n.png -crop 48x48+$((k*48))+$row +repage -scale 400% ')' -geometry +$((192*j))+$y -composite ); j=$((j+1))
 done
 convert /tmp/scene.png -gravity northwest -font DejaVu-Sans -pointsize 20 -fill '#ffdfaa' -annotate +23+27 "SCYLD      /      04G      •      B                                      $label" "${args[@]}" /tmp/Bframes/$(printf '%02d' $i).png
done
args=(); for i in {0..59}; do delay=$((12+i%2)); if ((i>=48));then delay=$((17-(i%3==1))); fi; args+=( -delay $delay /tmp/Bframes/$(printf '%02d' $i).png ); done
convert "${args[@]}" -loop 0 -layers Optimize SCYLD-Motion-B.gif
ffmpeg -loglevel error -y -i SCYLD-Motion-B.gif -vf fps=24 -pix_fmt yuv420p SCYLD-Motion-B.mp4
