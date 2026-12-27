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
from dataclasses import replace
import json
from pathlib import Path
import sys
import time
from typing import List

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "ref"))
sys.path.insert(0, str(ROOT / "scripts"))

from model_record import LinkClass, ModelRecord  # noqa: E402
from model_to_config import compile_model, program_bytes  # noqa: E402

CMD_READ_DBG = 0x03
MR_BASE_ADDR = 0x0008


def build_read_cmd(addr: int) -> bytes:
    """Three-byte read command: [CMD:8][ADDR_H:8][ADDR_L:8]."""
    return bytes([CMD_READ_DBG, (addr >> 8) & 0xFF, addr & 0xFF])


def read_model_words(io_obj) -> List[int]:
    words: List[int] = []
    for idx in range(8):
        io_obj.write(build_read_cmd(MR_BASE_ADDR + idx))
        resp = io_obj.read(2)
        if len(resp) != 2:
            raise TimeoutError(f"Short read for MR[{idx}] (got {len(resp)} bytes)")
        words.append((resp[0] << 8) | resp[1])
    return words


def compile_board_model(record: ModelRecord, clock_period_cycles: int | None = None) -> dict:
    """Convert capture periods to the 50 MHz emulator timer domain.

    Clocked captures report a minimum edge interval, which can be half a
    clock period. Require an independently measured full period for these.
    """
    if record.link_class == LinkClass.CLOCKED:
        if clock_period_cycles is None or clock_period_cycles <= 0:
            raise ValueError("Clocked capture needs a measured full clock period "
                             "in 50 MHz cycles before compiling")
        period = clock_period_cycles
    else:
        period = record.bit_period_cycles * 2
    return compile_model(replace(record, bit_period_cycles=period))


class _MockSerial:
    def __init__(self, words: List[int]):
        self._words = words
        self._buf = bytearray()

    def write(self, data: bytes) -> int:
        assert len(data) == 3 and data[0] == CMD_READ_DBG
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
    board_cfg = compile_board_model(sample)
    assert board_cfg["timers"][0]["bit_freq_hz"] == 250_000
    assert board_cfg["timers"][0]["tuning_word"] == 0x0147AE
    clocked = ModelRecord.from_words([int(w, 16) for w in
                                     "af00 0008 0000 0171 8a09 0790 0000 ff00".split()])
    try:
        compile_board_model(clocked)
        raise AssertionError("Expected a clock-period requirement")
    except ValueError:
        pass
    assert compile_board_model(clocked, 32)["timers"][0]["bit_freq_hz"] == 1_562_500
    print(
        "PASS scripts/basys3_read_model.py: mock CMD 0x03 readout "
        f"({[f'{w:04x}' for w in words]}) -> tuning=0x{cfg['timers'][0]['tuning_word']:06X}"
    )
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Read G0 Model Record from Basys3 over USB-UART")
    ap.add_argument("--port", default="/dev/ttyUSB1", help="Serial port (default: /dev/ttyUSB1)")
    ap.add_argument("--baud", type=int, default=115200, help="Baud rate (default: 115200)")
    ap.add_argument("--capture", action="store_true",
                    help="Arm a fresh 2^19-cycle board capture before reading")
    ap.add_argument("--program-bin-out", type=Path,
                    help="Write compiled setup firmware (does not load or start it)")
    ap.add_argument("--clock-period-cycles", type=int,
                    help="Measured full clock period in 50 MHz cycles for clocked records")
    ap.add_argument("--allow-ambiguous", action="store_true",
                    help="Permit firmware export with unresolved ambiguity flags")
    ap.add_argument("--test", action="store_true", help="Run mock loopback self-test")
    args = ap.parse_args()

    if args.test:
        return _run_tests()

    try:
        import serial  # type: ignore
    except ImportError as exc:
        print(f"ERROR: pyserial not installed ({exc}). Run: pip install pyserial", file=sys.stderr)
        return 1

    try:
        with serial.Serial(args.port, args.baud, timeout=1.0) as ser:
            ser.reset_input_buffer()
            if args.capture:
                ser.write(bytes([0x04, 0x00, 0x00]))
                ser.flush()
                # Capture is 20.97 ms at the board's 50 MHz clock.
                time.sleep(0.1)
            words = read_model_words(ser)
        rec = ModelRecord.from_words(words)
        print("Model Record words:", " ".join(f"{w:04x}" for w in words))
        print(rec.to_json())
        if rec.valid and not rec.unknown and rec.link_class == LinkClass.CLOCKED and args.clock_period_cycles is None:
            print("\nClocked capture: the raw interval may be half a clock period. "
                  "Supply --clock-period-cycles after measuring the full period to compile.")
            if args.program_bin_out:
                raise ValueError("Refusing firmware export without a measured full clock period")
            return 0
        config = compile_board_model(rec, args.clock_period_cycles)
        print("\nCompiled config:")
        print(json.dumps(config, indent=2))
        if args.program_bin_out:
            if config["warnings"] and not args.allow_ambiguous:
                raise ValueError("Ambiguous record: review warnings before exporting firmware "
                                 "(or use --allow-ambiguous explicitly)")
            args.program_bin_out.write_bytes(program_bytes(config["emu_program"]))
            print(f"Firmware written to {args.program_bin_out}")
        return 0
    except (ValueError, TimeoutError, OSError) as exc:
        print(f"ERROR: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    sys.exit(main())
