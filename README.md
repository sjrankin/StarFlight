# StarFlight

Stuart Rankin\
December 2026

A Godot 4.7 project that plots about 109,000 nearby stars in 3D, colored by B-V color
index, with the view centered on Sol.

I was inspired by a Google experiment from several years ago (https://stars.chromeexperiments.com/).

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
  the stars occupy; Stop slows over 1.5 seconds
- Names: chooses All Names (stars that have a common name, plus every star a constellation
  line touches, named by Bayer or Flamsteed designation or HD/HIP number), 100 Brightest
  (the 100 brightest named stars as seen from Sol), or No Names
- Constellations: toggles constellation lines (the patterns as seen from Sol, so they look
  distorted from anywhere else). Names and lines are hidden during Realistic flight.
- Brightness slider: overall star brightness

## Star Names and Constellations

StarFlight can display star names (for those stars in the catalog with names) and the constellations. 

https://github.com/user-attachments/assets/a9be5c80-d1b5-4842-9e92-66f052a0f582

Of interest is constellations are based on the sky seen from the Earth. So, when the camera moves through the stars, the constellation lines will be heavily distorted.

## StarFlight

StarFlight supports two types of flying through the stars, Realistic and Science Fiction.

### Realistic

This mode follows the laws of relativity and shifts the colors of stars ahead of the camera towards the blue end of the spectrum. Stars behind the camera are red-shifted. In realistic mode, the speed of the camera is set of 0.995c. Relatively makes the velocity seem faster relative to the Earth.

https://github.com/user-attachments/assets/616b7be0-15b3-4adf-a0f9-4990e55ef314

### Science Fiction

Science Fiction mode allows the camera to appear to ignore relativity and the speed of light and zooms around the stars at fictional velocities, just as you'd see in a science fiction movie.

https://github.com/user-attachments/assets/42386902-3a00-441c-ad63-ec3f875adaae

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
