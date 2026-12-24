#!/usr/bin/env python3
"""Encoding checks for instructions used by the generated emu_top firmware."""

from asm import assemble_line


def main() -> None:
    assert assemble_line("LUI x1, 0xF1", 0, {}, {}) == 0x91F1
    assert assemble_line("ORI x1, 0x05", 1, {}, {}) == 0x3105
    assert assemble_line("LOAD x4, x1, 5", 2, {}, {}) == 0x1415
    assert assemble_line("STORE x1, x2, -1", 3, {}, {}) == 0x212F
    for line in ("LOAD x1, x2, 8", "STORE x1, x2, -9", "ORI x1, 0x100", "LUI x1, 0x100"):
        try:
            assemble_line(line, 0, {}, {})
            raise AssertionError(f"expected invalid instruction to fail: {line}")
        except ValueError:
            pass
    print("PASS scripts/test_asm.py: LUI/ORI and peripheral LOAD/STORE encodings")


if __name__ == "__main__":
    main()
