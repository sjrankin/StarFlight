#!/usr/bin/env python3
"""Trims the full HYG catalog down to the columns StarFlight uses.

Usage: tools/trim_data.py [source.csv] [output.dat] [constellations.dat]

Keeps dist, absmag, ci, x, y, z, hip, proper (the star's common name) and designation;
drops stars with no known distance; rounds values. The designation (Bayer, Flamsteed, HD
or HIP name) is filled in only for unnamed stars that end or join constellation lines, so
those stars can still be labeled. The result (data/stars.dat) is small enough to commit.
Run tools/extract_constellations.py first so the constellation file exists.
"""
import csv
import sys

from designations import designation, line_stars

SOURCE = sys.argv[1] if len(sys.argv) > 1 else "data/hygdata_v41.dat"
OUTPUT = sys.argv[2] if len(sys.argv) > 2 else "data/stars.dat"
CONSTELLATIONS = sys.argv[3] if len(sys.argv) > 3 else "data/constellations.dat"
UNKNOWN_DISTANCE = 99999.0

# Only stars that end up in the output can be drawn, so find them before looking for line stars.
with open(SOURCE, newline="", encoding="utf-8") as source:
    KEPT_HIPS = {int(row["hip"]) for row in csv.DictReader(source)
                 if row["hip"] and float(row["dist"]) < UNKNOWN_DISTANCE}
with open(CONSTELLATIONS, encoding="utf-8") as constellations:
    LINE_STARS = line_stars(constellations, KEPT_HIPS)

with open(SOURCE, newline="", encoding="utf-8") as source, \
        open(OUTPUT, "w", newline="", encoding="utf-8") as output:
    reader = csv.DictReader(source)
    writer = csv.writer(output, lineterminator="\n")
    writer.writerow(["dist", "absmag", "ci", "x", "y", "z", "hip", "proper", "designation"])
    kept = 0
    for row in reader:
        if float(row["dist"]) >= UNKNOWN_DISTANCE:
            continue
        ci = row["ci"]
        hip = int(row["hip"]) if row["hip"] else 0
        label = ""
        if hip in LINE_STARS and not row["proper"]:
            label = designation(row, hip)
        writer.writerow([
            f"{float(row['dist']):.3f}",
            f"{float(row['absmag']):.3f}",
            f"{float(ci):.3f}" if ci else "",
            f"{float(row['x']):.4f}",
            f"{float(row['y']):.4f}",
            f"{float(row['z']):.4f}",
            row["hip"],
            row["proper"],
            label,
        ])
        kept += 1

print(f"Wrote {kept} stars to {OUTPUT}")
