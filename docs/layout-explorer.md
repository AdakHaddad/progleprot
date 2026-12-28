# Physical layout explorer

The website's **Physical design & artifacts** guide and home page include a
plan and exploded 3D view of the published OAS snapshot. Use the layer
checkboxes or Solo buttons to inspect Metal 1–4 and Via 1–3. **Vias only**
shows the interconnect cuts. Rotate, tilt, spread, pan and zoom to explore.
At 8× zoom the viewer loads polygon detail from spatial tiles. Click a
detailed polygon to see its layer and bounding box in micrometres. Full screen
is useful for a presentation. Keyboard users can focus the canvas and use
arrows and +/−.

## Data and limitations

The bundled [OAS](../website/public/layout/published.oas) is a snapshot of the
[published model](https://adakhaddad.github.io/progleprot/tinytapeout.oas).
Its SHA-256 and top-cell dimensions appear in the explorer. The view uses
drawing datatype 0 and flattens references for the selected layers. The
[official IHP layer map](https://github.com/IHP-GmbH/IHP-Open-PDK/blob/main/ihp-sg13cmos5l/libs.tech/klayout/tech/sg13cmos5l.lyp)
defines the layer numbers.

The 3D spacing and thickness are illustrative and exaggerated. Colors identify
layers, not nets. The view does not extract connectivity, transistors, physical
thickness, or signoff results. TopVia 1 and TopMetal 1 are absent in this
snapshot and are shown as unavailable. The snapshot is not automatically
updated when a new GDS is built.

## Regenerate

Install Python packages `gdstk` and `Pillow`, replace the OAS with the intended
published layout, and run from the repository root

```bash
python3 scripts/build_layout_explorer.py
```

The script writes the manifest, transparent overview images and gzip-compressed
polygon tiles. Review the source and SHA-256 when changing the snapshot.
Run `python3 scripts/test_layout_explorer.py` to validate the bundled tiles.
The browser requires the standard `DecompressionStream` API for detailed tiles.
