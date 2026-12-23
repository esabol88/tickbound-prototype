set -eu
for stage in turn walk hit collapse test preview; do node "$stage.cjs";done
sha256sum walk/*.png hit/*.png collapse/*.png >sheets.sha256
