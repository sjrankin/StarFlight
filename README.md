# StarFlight

Stuart Rankin\
December 2026

A Godot 4.7 project that plots about 109,000 nearby stars in 3D, colored by B-V color
index, with the view centered on Sol.

## Controls

<img src="Images/StarFlightUI.png" alt="View of the StarFlight main window and UI." width="1000">

- Drag: rotate in any direction
- Ctrl/Cmd/Shift + drag (or middle-drag): drag the stars
- Right-drag or Q/E: roll
- Mouse wheel, trackpad pinch or +/-: zoom
- Arrow keys: rotate
- Home, H or double-click: fly back to Sol (1.5 s)
- Fly button: SF (fast fly-through) or Realistic (near light speed, with relativistic
  aberration, Doppler shift and beaming) along a random route that stays inside the volume
  the stars occupy; Stop slows over 5 seconds
- Names: toggles name labels for stars that have a common name, plus every star a constellation
  line touches (named by Bayer or Flamsteed designation, or HD/HIP number)
- Constellations: toggles constellation lines (the patterns as seen from Sol, so they look
  distorted from anywhere else). Names and lines are hidden during Realistic flight.
- Brightness slider: overall star brightness

## Star data

`data/stars.dat` is a trimmed copy (distance, absolute magnitude, color index, x/y/z in
parsecs, Hipparcos number, common name) of the [HYG database](https://github.com/astronexus/HYG-Database) v4.1 by David
Nash, which merges the Hipparcos, Yale Bright Star and Gliese catalogs. HYG is licensed
[CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), so `stars.dat` is shared
under the same license. Stars with no known distance were removed and values were rounded.

`data/constellations.dat` holds the constellation lines (pairs of Hipparcos star numbers),
extracted from the "modern" sky culture of [Stellarium](https://github.com/Stellarium/stellarium),
whose text and data are also CC BY-SA 4.0.

To rebuild both files from their sources, run `tools/fetch_data.sh`.
