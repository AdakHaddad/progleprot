#!/usr/bin/env python3
"""Build presentation excerpts directly from the checked-in source files."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

# Each anchor is the first line shown. Notes describe the implementation at that location.
SLIDES = [
    ("Tiny Tapeout wrapper", "rtl/tt_um_protocol_emu.v", "    emu_top #(", 15,
     "The package wrapper connects the external pins to the emulator.",
     "This instance connects ui_in to the protocol inputs and uio_in[0:2] to the SPI host. The wrapper exposes status and masks protocol outputs with the direction bits.",
     "Why separate the package wrapper from the core?"),
    ("Core integration", "rtl/emu_top.v", "    // Basys3 compiles Model Records on the host", 16,
     "The discovery block is instantiated inside the integrated core.",
     "The generate condition controls whether discovery is included. Follow pin_in into disc_top and the debug index/data back out. The Tiny Tapeout instance uses the default enabled setting.",
     "What changes if discovery is disabled at elaboration?"),
    ("Measure transitions", "rtl/disc_top.v", "    edge_interval #(", 14,
     "Edge intervals feed the timing histogram.",
     "The interval unit observes pin zero here. The log bucket converts an interval to an index and the histogram counts observations. This timing path is not a general per-pin waveform recorder.",
     "Why use a histogram instead of one interval?"),
    ("Infer clock candidates", "hc/clock_infer.ml", "  let pin_rise =", 13,
     "Hardcaml expresses edge detection and saturating counters.",
     "The synchronized current and previous samples produce rising and falling masks. The saturating increment prevents counter wraparound. This Hardcaml source generates the Verilog used by the design.",
     "What happens when two pins have similar edge counts?"),
    ("Frame asynchronous data", "hc/async_framer.ml", "  let half_period =", 17,
     "The framer derives sampling intervals from the bit period.",
     "The half-period value supports start-bit alignment. The framer checks parity when enabled and records completed words or errors. In disc_top the instantiated default is 8N1 on pin zero.",
     "Why sample near the middle of a bit?"),
    ("Build the model", "hc/pin_role_infer.ml", "  let done_ = Variable.reg", 17,
     "Role estimates and status are stored alongside the record words.",
     "These registers hold validity, confidence, ambiguity and role fields. Eight 16-bit words form the Model Record. The inference is heuristic and may report ambiguity.",
     "Which fields should the host check before compiling?"),
    ("Pack the Model Record", "hc/pin_role_infer.ml", "  let w0 =", 17,
     "The record packs status, timing and role fields into 16-bit words.",
     "Word zero concatenates validity, unknown, class, confidence and ambiguity. Word one contains the period and word four packs role fields. Some fields are zero in this implementation, so inspect the source and specification together.",
     "How would you extend the record without breaking the host?"),
    ("Decode CPU instructions", "rtl/cpu_core.v", "                OP_LOAD: begin", 19,
     "The decoder selects register operands and memory operations.",
     "LOAD selects the destination and base register. STORE selects a base and source and asserts the write control. The pipeline later executes the operation against the memory-mapped peripherals.",
     "Why does a load need pipeline timing consideration?"),
    ("Execute the pipeline", "rtl/cpu_core.v", "    // Pipeline control", 22,
     "A state machine advances fetch, decode, execute and writeback.",
     "The pipeline can stall for dependencies or a WAIT operation. A taken branch redirects the fetch path. The state machine makes these sequencing decisions explicit.",
     "What must happen when WAIT stalls execution?"),
    ("Generate timing", "rtl/timer_coproc.v", "                // NCO phase accumulator", 14,
     "A 24-bit phase accumulator creates programmable timing.",
     "Each channel adds its tuning word every clock. The most significant phase bit supplies the normal NCO output. I2S modes use additional framing logic, so the simple frequency formula does not describe every mode.",
     "How does the tuning word determine output frequency?"),
    ("Route the pins", "rtl/pin_matrix.v", "    // Combinational output mux", 20,
     "Direction and source selection determine each output.",
     "For output-enabled pins, the mux selects CPU data or a timer source. Input-mode pins have their output enable cleared internally. The package wrapper exposes masked dedicated outputs.",
     "How would you route a timer to a different pin?"),
    ("Receive host commands", "rtl/host_if.v", "                            cmd   = shift_reg[15:8];", 12,
     "The SPI host extracts command, address and data from a 64-bit frame.",
     "The host interface shifts in a frame and decodes these fields. WRITE sends two 16-bit words to program memory in 16-bit mode. RUN starts execution. This SPI host link is separate from observed protocol signals.",
     "Which bits belong to the host command?"),
    ("Read program memory", "rtl/prog_ram.v", "    // Host write (synchronous)", 13,
     "Program memory has a synchronous write and registered read.",
     "The host writes instructions through one port while the CPU reads through the other. The read has a cycle of latency. On real hardware, explicitly load the program before starting the CPU.",
     "Why must the CPU account for the registered read?"),
    ("Compile a configuration", "scripts/model_to_config.py", "def compile_emu_program(", 17,
     "The host compiler emits CPU instructions for timer registers.",
     "This Python function builds 16-bit instructions that write tuning and mode registers, then configures the pin matrix. Compilation runs on the host. It produces configuration firmware, and full device behavior can require additional code.",
     "Which work happens in Python and which happens on the chip?"),
    ("Check transaction results", "sim/tb_emu_generated_config.v", "        dbg_idx = 5;", 15,
     "Assertions check the low and high acknowledgement samples.",
     "The testbench checks the sampled low response, then verifies the request output and high response. A loopback supplies the response in simulation. This is one integrated transaction and does not prove arbitrary peripheral behavior.",
     "How would you test a missing or delayed acknowledgement?"),
    ("Verify an integrated transaction", "sim/tb_emu_generated_config.v", "    emu_top #(", 15,
     "The testbench connects a simulated response to the integrated core.",
     "The testbench loads generated words through the external host path. Its pin loopback supplies an acknowledgement, allowing the test to check the low and high responses. The external host is a test interface; the package uses SPI.",
     "What does this test establish, and what remains untested?"),
]


def main():
    result = []
    for title, path, anchor, count, summary, notes, question in SLIDES:
        lines = (ROOT / path).read_text().splitlines()
        matches = [i for i, line in enumerate(lines) if line == anchor or line.startswith(anchor)]
        if len(matches) != 1:
            raise ValueError(f"{path}: expected one anchor {anchor!r}, found {len(matches)}")
        start = matches[0]
        excerpt = lines[start:start + count]
        result.append(dict(title=title, path=path, start=start + 1, end=start + len(excerpt),
                           code="\n".join(excerpt), text=summary, notes=notes, question=question))
    out = ROOT / "website/lib/rtl-excerpts.json"
    out.write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    main()
