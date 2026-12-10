#!/bin/sh
# Rebuilds the committed data files from their sources:
#   data/stars.dat           the HYG star database (Hipparcos + Yale Bright Star + Gliese,
#                            ~34 MB, CC BY-SA 4.0), trimmed by tools/trim_data.py, which also
#                            names the stars on constellation lines
#   data/constellations.dat  constellation lines from Stellarium's "modern" sky culture
#                            (~200 KB, CC BY-SA 4.0), extracted by tools/extract_constellations.py
# The extensions are .dat so Godot does not import them as translation tables.
set -eu
cd "$(dirname "$0")/.."
curl --fail --location --output data/hygdata_v41.dat \
  https://raw.githubusercontent.com/astronexus/HYG-Database/main/hyg/CURRENT/hygdata_v41.csv
curl --fail --location --output data/skyculture_modern.json \
  https://raw.githubusercontent.com/Stellarium/stellarium/master/skycultures/modern/index.json
python3 tools/extract_constellations.py data/skyculture_modern.json data/constellations.dat
# Run after the constellations: it names the stars on constellation lines.
python3 tools/trim_data.py data/hygdata_v41.dat data/stars.dat data/constellations.dat
