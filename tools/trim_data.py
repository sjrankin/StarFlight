#!/usr/bin/env python3
"""Trims the full HYG catalog down to the columns StarFlight uses.

Usage: tools/trim_data.py [source.csv] [output.dat]

Keeps dist, absmag, ci, x, y, z, hip, proper (the star's common name); drops stars with no known distance; rounds values.
The result (data/stars.dat) is small enough to commit.
"""
import csv
import sys

SOURCE = sys.argv[1] if len(sys.argv) > 1 else "data/hygdata_v41.dat"
OUTPUT = sys.argv[2] if len(sys.argv) > 2 else "data/stars.dat"
UNKNOWN_DISTANCE = 99999.0

with open(SOURCE, newline="", encoding="utf-8") as source, \
        open(OUTPUT, "w", newline="", encoding="utf-8") as output:
    reader = csv.DictReader(source)
    writer = csv.writer(output, lineterminator="\n")
    writer.writerow(["dist", "absmag", "ci", "x", "y", "z", "hip", "proper"])
    kept = 0
    for row in reader:
        if float(row["dist"]) >= UNKNOWN_DISTANCE:
            continue
        ci = row["ci"]
        writer.writerow([
            f"{float(row['dist']):.3f}",
            f"{float(row['absmag']):.3f}",
            f"{float(ci):.3f}" if ci else "",
            f"{float(row['x']):.4f}",
            f"{float(row['y']):.4f}",
            f"{float(row['z']):.4f}",
            row["hip"],
            row["proper"],
        ])
        kept += 1

print(f"Wrote {kept} stars to {OUTPUT}")
