#!/usr/bin/env python3
"""Validate the bundled explorer's source hash and binary tile records."""
import gzip
import hashlib
import json
from pathlib import Path
import struct

ROOT = Path(__file__).resolve().parents[1] / "website/public/layout"


def main():
    m = json.loads((ROOT / "manifest.json").read_text())
    assert hashlib.sha256((ROOT / "published.oas").read_bytes()).hexdigest() == m["sha256"]
    assert len(m["tiles"]) == len(set(m["tiles"]))
    counts = [0] * len(m["layers"])
    for key in m["tiles"]:
        raw = gzip.decompress((ROOT / "tiles" / (key + ".bin.gz")).read_bytes())
        assert raw[:4] == b"PGL1", key
        count, = struct.unpack_from("<I", raw, 4)
        pos = 8
        for _ in range(count):
            layer, n, _reserved = struct.unpack_from("<BBH", raw, pos)
            pos += 4
            assert layer < len(counts) and (n == 0 or n >= 3), key
            length = 4 if n == 0 else 2 * n
            points = struct.unpack_from("<" + "I" * length, raw, pos)
            pos += length * 4
            assert all(x <= m["widthNm"] for x in points[::2]), key
            assert all(y <= m["heightNm"] for y in points[1::2]), key
            counts[layer] += 1
        assert pos == len(raw), key
    # Shapes crossing tile boundaries appear in each intersected tile.
    assert all(n >= l["count"] for n, l in zip(counts, m["layers"]))
    print(f"PASS {len(m['tiles'])} tiles, source hash and polygon records")


if __name__ == "__main__":
    main()
