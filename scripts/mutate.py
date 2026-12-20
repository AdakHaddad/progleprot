#!/usr/bin/env python3
"""B2: Lightweight Verilog mutation-testing runner.

Injects single-line operator/constant mutations into temporary copies of RTL
files, compiles with iverilog, runs the testbench, and reports kill rate.
Never modifies repository RTL files in place.
"""

import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

MUTATIONS = [
    ("eq_to_neq", re.compile(r"=="), "!="),
    ("neq_to_eq", re.compile(r"!="), "=="),
    ("gt_to_lt", re.compile(r"(?<![<>=!])>(?![>=])"), "<"),
    ("plus1_to_plus2", re.compile(r"\+\s*1'b1"), "+ 2'd2"),
    ("assign1_to_0", re.compile(r"<=\s*1'b1\s*;"), "<= 1'b0;"),
    ("assign0_to_1", re.compile(r"<=\s*1'b0\s*;"), "<= 1'b1;"),
]

SUITES = {
    "m1": {
        "tb": "sim/tb_m1.v",
        "srcs": [
            "rtl_legacy/m1_top.v",
            "rtl/edge_interval.v",
            "rtl/log_bucket.v",
            "rtl/histogram.v",
            "rtl/peak_detect.v",
        ],
        "targets": [
            "rtl/edge_interval.v",
            "rtl/log_bucket.v",
            "rtl/histogram.v",
            "rtl/peak_detect.v",
        ],
    },
    "edge_rst": {
        "tb": "sim/tb_edge_interval_rst.v",
        "srcs": [
            "rtl/edge_interval.v",
        ],
        "targets": [
            "rtl/edge_interval.v",
        ],
    },
    "a1_a2": {
        "tb": "sim/tb_disc_a1_a2.v",
        "srcs": [
            "rtl/gen/async_framer.v",
            "rtl/gen/clock_infer.v",
        ],
        "targets": [
            "rtl/gen/async_framer.v",
            "rtl/gen/clock_infer.v",
        ],
    },
}


def run_sim(srcs, tb, tmpdir, timeout_s=5):
    vvp_path = os.path.join(tmpdir, "mut.vvp")
    cmd_c = ["iverilog", "-g2012", "-o", vvp_path, "-Isim", "-Irtl", "-Irtl_legacy", tb, *srcs]
    c = subprocess.run(cmd_c, capture_output=True, text=True, timeout=timeout_s)
    if c.returncode != 0:
        return "COMPILE_ERR"
    try:
        r = subprocess.run(["vvp", vvp_path], capture_output=True, text=True, timeout=timeout_s)
    except subprocess.TimeoutExpired:
        return "KILLED_TIMEOUT"
    out = r.stdout + r.stderr
    if r.returncode != 0 or "FAIL" in out or "ALL TESTS PASSED" not in out:
        return "KILLED"
    return "SURVIVED"


def generate_mutants(filepath: Path, max_per_file: int):
    lines = filepath.read_text().splitlines(keepends=True)
    mutants = []
    for idx, line in enumerate(lines):
        stripped = line.lstrip()
        if stripped.startswith("//") or stripped.startswith("parameter") or stripped.startswith("localparam"):
            continue
        for mname, pat, repl in MUTATIONS:
            if pat.search(line):
                new_line = pat.sub(repl, line, count=1)
                if new_line != line:
                    new_src = "".join(lines[:idx] + [new_line] + lines[idx + 1 :])
                    mutants.append((idx + 1, mname, new_src))
                    if len(mutants) >= max_per_file:
                        return mutants
    return mutants


def main():
    ap = argparse.ArgumentParser(description="Verilog mutation testing")
    ap.add_argument("--suite", default="m1", choices=sorted(SUITES.keys()))
    ap.add_argument("--max-per-file", type=int, default=8)
    args = ap.parse_args()

    suite = SUITES[args.suite]
    root = Path(__file__).resolve().parent.parent
    os.chdir(root)

    with tempfile.TemporaryDirectory() as tmpdir:
        # Baseline check
        base = run_sim(suite["srcs"], suite["tb"], tmpdir)
        if base != "SURVIVED":
            print(f"ERROR: baseline simulation did not pass ({base})", file=sys.stderr)
            return 2

        total_valid = 0
        total_killed = 0
        for target in suite["targets"]:
            tpath = Path(target)
            mutants = generate_mutants(tpath, args.max_per_file)
            killed = 0
            valid = 0
            survived_list = []
            for lineno, mname, new_src in mutants:
                mut_file = Path(tmpdir) / tpath.name
                mut_file.write_text(new_src)
                mod_srcs = [str(mut_file) if s == target else s for s in suite["srcs"]]
                res = run_sim(mod_srcs, suite["tb"], tmpdir)
                if res == "COMPILE_ERR":
                    continue
                valid += 1
                if res.startswith("KILLED"):
                    killed += 1
                else:
                    survived_list.append(f"L{lineno}:{mname}")
            total_valid += valid
            total_killed += killed
            rate = (100.0 * killed / valid) if valid else 0.0
            surv_note = f" survived={survived_list}" if survived_list else ""
            print(f"{target:24s}: {killed:2d}/{valid:2d} killed ({rate:5.1f}%){surv_note}")

        overall = (100.0 * total_killed / total_valid) if total_valid else 0.0
        print(f"TOTAL ({args.suite}): {total_killed}/{total_valid} killed ({overall:.1f}%)")
        return 0 if total_valid > 0 else 1


if __name__ == "__main__":
    sys.exit(main())
