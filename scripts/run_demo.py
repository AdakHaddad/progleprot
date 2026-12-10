#!/usr/bin/env python3
"""D3: End-to-end discovery -> Model Record -> config compiler demo (simulation)."""

from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "ref"))
sys.path.insert(0, str(ROOT / "scripts"))

from model_record import ModelRecord  # noqa: E402
from model_to_config import compile_model  # noqa: E402


def main() -> int:
    vvp = "/tmp/tb_c4_demo.vvp"
    srcs = [
        "sim/tb_c4_closed_loop.v",
        "rtl/emu_top.v",
        "rtl/cpu_core.v",
        "rtl/timer_coproc.v",
        "rtl/pin_matrix.v",
        "rtl/host_if.v",
        "rtl/prog_ram.v",
        "rtl/disc_top.v",
        "rtl/histogram.v",
        "rtl/peak_detect.v",
        "rtl/gen/edge_interval.v",
        "rtl/gen/log_bucket.v",
        "rtl/gen/async_framer.v",
        "rtl/gen/clock_infer.v",
        "rtl/gen/pin_role_infer.v",
    ]
    print("[1/3] Compiling emu_top + disc_top (Hardcaml-generated discovery RTL)...")
    c = subprocess.run(
        ["iverilog", "-g2012", "-o", vvp, "-Irtl", *srcs],
        cwd=ROOT,
        capture_output=True,
        text=True,
    )
    if c.returncode != 0:
        print(c.stderr, file=sys.stderr)
        return c.returncode

    print("[2/3] Running closed-loop discovery simulation on unknown pin_in[0] stream...")
    r = subprocess.run(["vvp", vvp], cwd=ROOT, capture_output=True, text=True)
    if r.returncode != 0 or "PASS C4" not in r.stdout:
        print(r.stdout)
        print(r.stderr, file=sys.stderr)
        return 1

    words = [0] * 8
    found = 0
    for line in r.stdout.splitlines():
        m = re.match(r"MR\[(\d)\]\s*=\s*0x([0-9a-fA-F]{4})", line.strip())
        if m:
            words[int(m.group(1))] = int(m.group(2), 16)
            found += 1
    assert found == 8, f"Expected 8 Model Record words, got {found}"

    rec = ModelRecord.from_words(words)
    print("      Read Model Record words:", " ".join(f"{w:04x}" for w in words))
    print(
        f"      Decoded: valid={rec.valid} unknown={rec.unknown} "
        f"link_class={rec.link_class} conf={rec.confidence}/15 "
        f"bit_period={rec.bit_period_cycles} cyc ({50e6/rec.bit_period_cycles:.0f} bps) "
        f"pin_tx={rec.pin_tx_mosi} frames={rec.frames_seen}"
    )

    print("[3/3] Compiling Model Record -> timer_coproc + pin_matrix settings (C3)...")
    cfg = compile_model(rec)
    t0 = cfg["timers"][0]
    print(
        f"      Timer0: mode=0x{t0['mode']:x} (NCO_CLK) "
        f"tuning_word=0x{t0['tuning_word']:06X} "
        f"word_bits={t0['word_bits']} stop_bits={t0['stop_bits']}"
    )
    print(f"      Pin0:   {cfg['pin_matrix'][0]}")
    print("PASS make demo: end-to-end discovery -> Model Record -> config complete")
    return 0


if __name__ == "__main__":
    sys.exit(main())
