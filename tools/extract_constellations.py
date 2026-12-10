#!/usr/bin/env python3
"""Extracts constellation stick-figure lines from Stellarium's "modern" sky culture.

Usage: tools/extract_constellations.py [index.json] [output.dat]

Reads skycultures/modern/index.json from https://github.com/Stellarium/stellarium
(text and data CC BY-SA 4.0). Each output line is one connected polyline:
the constellation name, a tab, then space-separated Hipparcos (HIP) star numbers.
"""
import json
import sys

SOURCE = sys.argv[1] if len(sys.argv) > 1 else "data/skyculture_modern.json"
OUTPUT = sys.argv[2] if len(sys.argv) > 2 else "data/constellations.dat"

with open(SOURCE, encoding="utf-8") as source:
    culture = json.load(source)

count = 0
with open(OUTPUT, "w", encoding="utf-8", newline="\n") as output:
    for constellation in culture["constellations"]:
        name = constellation.get("common_name", {}).get("native") or constellation["id"]
        for polyline in constellation.get("lines", []):
            output.write(f"{name}\t{' '.join(str(hip) for hip in polyline)}\n")
            count += 1

print(f"Wrote {count} polylines to {OUTPUT}")
