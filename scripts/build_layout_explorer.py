#!/usr/bin/env python3
"""Export tiled geometry and layer overviews from a published CMOS5L OAS file.

Requires gdstk and Pillow. Coordinates are quantized to the PDK's 1 nm grid.
The original OAS remains the authoritative layout.
"""
import argparse
import gzip
import hashlib
import json
import math
from pathlib import Path
import struct

import gdstk
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
LAYERS = [
    ("Metal 1", 8, "#48c8ad"),
    ("Via 1", 19, "#f7c66b"),
    ("Metal 2", 10, "#63a9f5"),
    ("Via 2", 29, "#ff9271"),
    ("Metal 3", 30, "#b89bfa"),
    ("Via 3", 49, "#f47db0"),
    ("Metal 4", 50, "#e5dc79"),
    ("TopVia 1", 125, "#e6a4ed"),
    ("TopMetal 1", 126, "#8ce2ef"),
]
TILE = 128_000  # nm


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--input", type=Path, default=ROOT / "website/public/layout/published.oas")
    ap.add_argument("--output", type=Path, default=ROOT / "website/public/layout")
    args = ap.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    tiles_dir = args.output / "tiles"
    tiles_dir.mkdir(exist_ok=True)
    lib = gdstk.read_oas(str(args.input))
    if len(lib.top_level()) != 1:
        raise ValueError("Expected one top-level cell")
    top = lib.top_level()[0]
    bounds = top.bounding_box()
    if bounds[0] != (0.0, 0.0):
        raise ValueError("Expected layout origin at (0,0)")
    width, height = (round(v * 1000) for v in bounds[1])
    nx, ny = math.ceil(width / TILE), math.ceil(height / TILE)
    tiles = {(x, y): bytearray() for y in range(ny) for x in range(nx)}
    counts = {(x, y): 0 for x, y in tiles}
    layers = []
    for layer_idx, (name, number, color) in enumerate(LAYERS):
        polygons = top.get_polygons(layer=number, datatype=0, apply_repetitions=True, include_paths=True)
        image_width = 2048
        image_height = round(image_width * height / width)
        im = Image.new("RGBA", (image_width, image_height))
        draw = ImageDraw.Draw(im)
        scale = image_width / width
        for polygon in polygons:
            pts = [(round(float(x) * 1000), round(float(y) * 1000)) for x, y in polygon.points]
            if len(pts) < 3:
                continue
            x0, x1 = min(p[0] for p in pts), max(p[0] for p in pts)
            y0, y1 = min(p[1] for p in pts), max(p[1] for p in pts)
            # Draw the real polygons into a low-resolution transparent overview.
            draw.polygon([(x * scale, (height-y) * scale) for x, y in pts], fill=color)
            rect = len(pts) == 4 and set(pts) == {(x0,y0),(x0,y1),(x1,y0),(x1,y1)}
            if rect:
                record = struct.pack("<BBHIIII", layer_idx, 0, 0, x0, y0, x1, y1)
            else:
                if len(pts) > 255:
                    raise ValueError("Polygon has more than 255 vertices")
                record = struct.pack("<BBH", layer_idx, len(pts), 0)
                record += b"".join(struct.pack("<II", x, y) for x, y in pts)
            # Store shapes in every intersected tile. The viewer deduplicates them.
            for ty in range(max(0, y0 // TILE), min(ny-1, y1 // TILE) + 1):
                for tx in range(max(0, x0 // TILE), min(nx-1, x1 // TILE) + 1):
                    tiles[(tx,ty)].extend(record)
                    counts[(tx,ty)] += 1
        im.save(args.output / f"layer-{layer_idx}.png", optimize=True)
        layers.append(dict(name=name, gds=number, datatype=0, color=color, count=len(polygons)))
        print(name, len(polygons), flush=True)
        del polygons
    for (x,y), data in tiles.items():
        if not data:
            continue
        raw = b"PGL1" + struct.pack("<I", counts[(x,y)]) + data
        (tiles_dir / f"{x}-{y}.bin.gz").write_bytes(gzip.compress(raw, compresslevel=6, mtime=0))
    meta = dict(top=top.name, widthNm=width, heightNm=height, tileNm=TILE,
                nx=nx, ny=ny, layers=layers,
                sha256=hashlib.sha256(args.input.read_bytes()).hexdigest(),
                tiles=[f"{x}-{y}" for (x,y), data in tiles.items() if data],
                source="https://adakhaddad.github.io/progleprot/tinytapeout.oas",
                layerMap="https://github.com/IHP-GmbH/IHP-Open-PDK/blob/main/ihp-sg13cmos5l/libs.tech/klayout/tech/sg13cmos5l.lyp")
    (args.output / "manifest.json").write_text(json.dumps(meta, indent=2) + "\n")


if __name__ == "__main__":
    main()
