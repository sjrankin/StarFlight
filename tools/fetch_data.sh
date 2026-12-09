#!/bin/sh
# Rebuilds data/stars.dat (the trimmed catalogue the game loads) from the full HYG database
# (Hipparcos + Yale Bright Star + Gliese, ~34 MB, CC BY-SA 4.0) at
# https://github.com/astronexus/HYG-Database. Only needed to regenerate stars.dat; the
# trimmed file is committed. The extensions are .dat so Godot does not import them as
# translation tables.
set -eu
cd "$(dirname "$0")/.."
curl --fail --location --output data/hygdata_v41.dat \
  https://raw.githubusercontent.com/astronexus/HYG-Database/main/hyg/CURRENT/hygdata_v41.csv
python3 tools/trim_data.py data/hygdata_v41.dat data/stars.dat
