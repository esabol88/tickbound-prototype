set -e
i=0
for n in Wenna Hrefna Brand Halvar Garmund; do
convert Source.png -crop $((420-6*(i==3)))x660+$((i*430+12))+45 +repage -channel A -threshold 50% +channel -trim +repage -filter Lanczos -resize x44 -unsharp 0x0.7+0.85+0 -channel A -threshold 45% +channel -gravity south -background none -extent 48x47 -gravity north -extent 48x48 PNG32:$n.png
i=$((i+1))
done
convert Brand.png -fill '#281718' -draw 'point 27,17 point 28,17 point 33,17' -fill '#ffd8ad' -draw 'point 26,17 point 32,17' PNG32:Brand.png
convert Wenna.png -fill '#46241e' -draw 'point 27,21 point 28,21 point 29,21' PNG32:Wenna.png
