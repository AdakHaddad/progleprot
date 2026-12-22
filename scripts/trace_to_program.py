#!/usr/bin/env python3
"""Compile an externally captured pin trace into host-loaded replay records."""

import argparse
import csv
import json
from pathlib import Path
import sys
from typing import Iterable, Mapping

MIN_DURATION = 4
MAX_RECORDS = 64
CMD_WRITE = 0x01
CMD_RUN = 0x03


def _number(value: object, field: str) -> int:
    if isinstance(value, bool):
        raise ValueError(f"{field} must be an integer")
    if isinstance(value, int):
        return value
    text = str(value).strip()
    try:
        return int(text, 0)
    except ValueError:
        try:
            return int(text, 10)
        except ValueError as exc:
            raise ValueError(f"invalid {field}: {value!r}") from exc


def compile_trace(
    events: Iterable[Mapping[str, object]], end_cycle: int
) -> list[int]:
    """Return CMD_WRITE payloads for cycle,pins,oe samples and a final end cycle."""
    normalized = []
    for index, event in enumerate(events):
        cycle = _number(event["cycle"], f"event {index} cycle")
        pins = _number(event["pins"], f"event {index} pins")
        oe = _number(event["oe"], f"event {index} oe")
        if cycle < 0:
            raise ValueError("cycle values must be non-negative")
        if not 0 <= pins <= 0xFF or not 0 <= oe <= 0xFF:
            raise ValueError("pins and oe must be 8-bit values")
        if normalized and cycle <= normalized[-1][0]:
            raise ValueError("cycle values must be strictly increasing")
        normalized.append((cycle, pins, oe))

    if not normalized:
        raise ValueError("trace must contain at least one event")
    if normalized[0][0] != 0:
        raise ValueError("the first event must start at cycle 0")
    if not isinstance(end_cycle, int) or isinstance(end_cycle, bool):
        raise ValueError("end_cycle must be an integer")
    if end_cycle <= normalized[-1][0]:
        raise ValueError("end_cycle must be later than the final event")

    compressed = []
    for event in normalized:
        if compressed and event[1:] == compressed[-1][1:]:
            continue
        compressed.append(event)
    if len(compressed) > MAX_RECORDS:
        raise ValueError(f"trace exceeds the {MAX_RECORDS}-record program capacity")

    payloads = []
    for index, (cycle, pins, oe) in enumerate(compressed):
        stop_cycle = compressed[index + 1][0] if index + 1 < len(compressed) else end_cycle
        duration = stop_cycle - cycle
        if duration < MIN_DURATION:
            raise ValueError(
                f"state at cycle {cycle} lasts {duration} cycles; "
                f"minimum is {MIN_DURATION}"
            )
        if duration > 0xFFFF:
            raise ValueError(
                f"state at cycle {cycle} lasts {duration} cycles; "
                "maximum is 65535"
            )
        payloads.append((pins << 24) | (oe << 16) | duration)
    return payloads


def host_frame(command: int, address: int, data: int = 0) -> int:
    if not 0 <= address <= 0xFFFF:
        raise ValueError("host address must be 16-bit")
    return ((data & 0xFFFFFFFF) << 32) | (address << 16) | (command << 8)


def make_output(payloads: list[int]) -> dict[str, object]:
    frames = [
        f"0x{host_frame(CMD_WRITE, index * 2, payload):016X}"
        for index, payload in enumerate(payloads)
    ]
    word_count = len(payloads) * 2
    frames.append(f"0x{host_frame(CMD_RUN, word_count):016X}")
    return {
        "format": "host-trace-program-v1",
        "record_format": "{pins[7:0], oe[7:0], duration_cycles[15:0]}",
        "record_count": len(payloads),
        "run_word_count": word_count,
        "frames_msb_first": frames,
    }


def _read_csv(path: Path) -> list[dict[str, object]]:
    with path.open(newline="", encoding="utf-8") as csv_file:
        reader = csv.DictReader(csv_file)
        required = {"cycle", "pins", "oe"}
        if reader.fieldnames is None or not required.issubset(reader.fieldnames):
            raise ValueError("CSV header must contain cycle,pins,oe")
        return list(reader)


def _self_test() -> int:
    events = [
        {"cycle": 0, "pins": "0xA5", "oe": "0xFF"},
        {"cycle": 100, "pins": "0x3C", "oe": "0x0F"},
        {"cycle": 200, "pins": "0x55", "oe": "0x0F"},
    ]
    payloads = compile_trace(events, 300)
    assert payloads == [0xA5FF0064, 0x3C0F0064, 0x550F0064]
    output = make_output(payloads)
    assert output["run_word_count"] == 6
    assert output["frames_msb_first"][-1] == "0x0000000000060300"

    invalid = [
        ([{"cycle": 0, "pins": 0, "oe": 1}, {"cycle": 3, "pins": 1, "oe": 1}], 8),
        ([{"cycle": 1, "pins": 0, "oe": 1}], 8),
        ([{"cycle": 0, "pins": 0, "oe": 0}], 70000),
    ]
    for trace, end_cycle in invalid:
        try:
            compile_trace(trace, end_cycle)
        except ValueError:
            pass
        else:
            raise AssertionError("invalid trace was accepted")
    print("PASS trace_to_program.py: host frames, timing bounds, and validation")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("csv", nargs="?", type=Path, help="CSV with cycle,pins,oe columns")
    parser.add_argument("--end-cycle", type=int, help="cycle at which the trace ends")
    parser.add_argument("-o", "--output", type=Path, help="write JSON output (default: stdout)")
    parser.add_argument(
        "--frames-mem",
        type=Path,
        help="also write one 64-bit MSB-first host frame per line",
    )
    parser.add_argument("--test", action="store_true", help="run self-tests")
    args = parser.parse_args()

    if args.test:
        return _self_test()
    if args.csv is None or args.end_cycle is None:
        parser.error("csv and --end-cycle are required unless --test is used")

    try:
        output = make_output(compile_trace(_read_csv(args.csv), args.end_cycle))
    except (OSError, ValueError, KeyError) as exc:
        print(f"trace_to_program: {exc}", file=sys.stderr)
        return 1

    rendered = json.dumps(output, indent=2) + "\n"
    if args.output is None:
        sys.stdout.write(rendered)
    else:
        args.output.write_text(rendered, encoding="utf-8")
    if args.frames_mem is not None:
        frames = output["frames_msb_first"]
        args.frames_mem.write_text(
            "".join(f"{frame[2:]}\n" for frame in frames), encoding="ascii"
        )
    return 0


if __name__ == "__main__":
    sys.exit(main())
