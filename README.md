# StarFlight

A Godot 4.7 project that plots about 109,000 nearby stars in 3D, coloured by B-V colour
index, with the view centred on Sol.

Run it with `godot --path .` or open the folder in the Godot editor.

## Controls

- Drag: rotate in any direction
- Ctrl/Cmd/Shift + drag (or middle-drag): drag the stars
- Right-drag or Q/E: roll
- Mouse wheel, trackpad pinch or +/-: zoom
- Arrow keys: rotate
- Home or H: return to Sol

## Star data

`data/stars.dat` is a trimmed copy (distance, absolute magnitude, colour index, x/y/z in
parsecs) of the [HYG database](https://github.com/astronexus/HYG-Database) v4.1 by David
Nash, which merges the Hipparcos, Yale Bright Star and Gliese catalogues. HYG is licensed
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), so `stars.dat` is shared
under the same licence. Stars with no known distance were removed and values were rounded.

To rebuild it from the full catalogue, run `tools/fetch_data.sh`.
