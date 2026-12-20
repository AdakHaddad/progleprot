#!/usr/bin/env python3
"""D2 prep: Host-side Basys3 USB-UART Model Record readout client.

Sends CMD 0x03 for ADDR=0x0008..0x000F over 115200 8N1 serial, parses the
8x16-bit big-endian response into a G0 ModelRecord, and compiles it via
scripts/model_to_config.py.

Usage:
    python3 scripts/basys3_read_model.py --port /dev/ttyUSB1
    python3 scripts/basys3_read_model.py --test
"""

import argparse
import json
from pathlib import Path
import sys
from typing import List

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "ref"))
sys.path.insert(0, str(ROOT / "scripts"))

from model_record import LinkClass, ModelRecord  # noqa: E402
from model_to_config import compile_model  # noqa: E402

CMD_READ_DBG = 0x03
MR_BASE_ADDR = 0x0008


def build_read_cmd(addr: int) -> bytes:
    """5-byte command frame: [CMD:8][ADDR_H:8][ADDR_L:8][DATA_H:8][DATA_L:8]."""
    return bytes([CMD_READ_DBG, (addr >> 8) & 0xFF, addr & 0xFF, 0x00, 0x00])


def read_model_words(io_obj) -> List[int]:
    words: List[int] = []
    for idx in range(8):
        io_obj.write(build_read_cmd(MR_BASE_ADDR + idx))
        resp = io_obj.read(2)
        if len(resp) != 2:
            raise TimeoutError(f"Short read for MR[{idx}] (got {len(resp)} bytes)")
        words.append((resp[0] << 8) | resp[1])
    return words


class _MockSerial:
    def __init__(self, words: List[int]):
        self._words = words
        self._buf = bytearray()

    def write(self, data: bytes) -> int:
        assert len(data) == 5 and data[0] == CMD_READ_DBG
        addr = (data[1] << 8) | data[2]
        w = self._words[addr - MR_BASE_ADDR]
        self._buf.extend([(w >> 8) & 0xFF, w & 0xFF])
        return len(data)

    def read(self, n: int) -> bytes:
        out = bytes(self._buf[:n])
        del self._buf[:n]
        return out


def _run_tests() -> int:
    sample = ModelRecord(
        valid=True,
        unknown=False,
        link_class=LinkClass.ASYNC,
        confidence=15,
        bit_period_cycles=100,
        word_bits=8,
        pin_tx_mosi=0,
        active_pins=0x01,
        n_data_pins=1,
        frames_seen=3,
    )
    mock = _MockSerial(sample.to_words())
    words = read_model_words(mock)
    rec = ModelRecord.from_words(words)
    assert rec == sample
    cfg = compile_model(rec)
    assert cfg["timers"][0]["tuning_word"] == 0x028F5C
    print(
        "PASS scripts/basys3_read_model.py: mock CMD 0x03 readout "
        f"({[f'{w:04x}' for w in words]}) -> tuning=0x{cfg['timers'][0]['tuning_word']:06X}"
    )
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Read G0 Model Record from Basys3 over USB-UART")
    ap.add_argument("--port", default="/dev/ttyUSB1", help="Serial port (default: /dev/ttyUSB1)")
    ap.add_argument("--baud", type=int, default=115200, help="Baud rate (default: 115200)")
    ap.add_argument("--test", action="store_true", help="Run mock loopback self-test")
    args = ap.parse_args()

    if args.test:
        return _run_tests()

    try:
        import serial  # type: ignore
    except ImportError as exc:
        print(f"ERROR: pyserial not installed ({exc}). Run: pip install pyserial", file=sys.stderr)
        return 1

    with serial.Serial(args.port, args.baud, timeout=1.0) as ser:
        words = read_model_words(ser)
    rec = ModelRecord.from_words(words)
    print("Model Record words:", " ".join(f"{w:04x}" for w in words))
    print(rec.to_json())
    print("\nCompiled config:")
    print(json.dumps(compile_model(rec), indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
