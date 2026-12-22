set -e
mkdir -p /tmp/frames
convert ../../../art/painted/Scenes/town_square/base_sound.png -crop 960x295+1650+245 +repage -gravity north -background '#111420' -splice 0x49 /tmp/scene.png
b=(0 0 1 2 3 4 4 4 4 5 6 7)
for i in {0..35}; do
 j=0; args=(); label='IDLE   /   8 FPS'; row=0; y=77
 for n in Spear-Watch Captain Beorn Osric Clan-Sword-Guard; do
 k=$(((i+3*j)%16))
 if ((i>=16 && i<24)); then k=$((i-16)); row=48; label='MARCH   /   8 FPS'; y=$((77+k*4)); fi
 if ((i>=24)); then k=${b[i-24]}; row=96; label='BRACE   /   6 FPS'; y=109; fi
 args+=( -fill '#07081990' -draw "ellipse $((96+192*j)),$((y+188)) 57,10 0,360" '(' ../04G-motion/$n.png -crop 48x48+$((k*48))+$row +repage -scale 400% ')' -geometry +$((192*j))+$y -composite ); j=$((j+1))
 done
 convert /tmp/scene.png -gravity northwest -font DejaVu-Sans -pointsize 20 -fill '#ffdfaa' -annotate +23+32 "SCYLD      /      04G      •      v4                                     $label" "${args[@]}" /tmp/frames/$(printf '%02d' $i).png
done
args=(); for i in {0..35}; do delay=$((12+i%2)); if ((i>=24));then delay=$((17-(i%3==1))); fi; args+=( -delay $delay /tmp/frames/$(printf '%02d' $i).png ); done
convert "${args[@]}" -loop 0 -layers Optimize Motion.gif
ffmpeg -loglevel error -y -i Motion.gif -vf fps=24 -pix_fmt yuv420p Motion.mp4
