# Protocol Discovery Core - Makefile

IVERILOG = iverilog -g2012
VVP = vvp
PS2_RTL = rtl/edge_interval.v rtl/histogram.v rtl/log_bucket.v rtl/peak_detect.v rtl/m1_top.v rtl/ps2_detect.v
RTL = rtl/edge_interval.v rtl/histogram.v rtl/log_bucket.v rtl/peak_detect.v \
      rtl/m1_top.v rtl/uart_framer.v rtl/m2_top.v \
      rtl/encoding_layer.v \
      rtl/spi_detect.v rtl/i2c_detect.v rtl/m3_top.v \
      rtl/fingerprint_rom.v rtl/fingerprint_matcher.v rtl/ranked_output.v rtl/m4_top.v \
      rtl/pin_role_discovery.v rtl/m5_top.v \
      rtl/pdis_sequencer.v rtl/sequencer_compiler.v rtl/prog_rom.v rtl/m6_top.v \
      rtl/ps2_detect.v rtl/can_detect.v
TT_TOP_RTL = rtl/tt_um_protocol_emu.v rtl/emu_top.v rtl/cpu_core.v rtl/timer_coproc.v \
             rtl/pin_matrix.v rtl/host_if.v rtl/prog_ram.v rtl/disc_top.v \
             rtl/histogram.v rtl/peak_detect.v rtl/gen/edge_interval.v \
             rtl/gen/log_bucket.v rtl/gen/async_framer.v rtl/gen/clock_infer.v \
             rtl/gen/pin_role_infer.v

.PHONY: all sim sweep m1 m2 m3 m4 m5 m6 ps2 clean disc mutate hc_test nco_test demo trace_test host_trace_test tt_host_test tt_sim stress formal emu_config_test basys3_loader_test basys3_discovery_test pcm5102_i2s_test i2s_discovery_replay_test basys3_i2s_uart_test

all: m1 m2 m3 m4 m5 m6

# M1: Edge interval + histogram + peak detect
m1:
	$(IVERILOG) -o sim.vvp $(RTL) sim/tb_m1.v
	$(VVP) sim.vvp

# M1 parameter sweep
sweep:
	for c in "2 12" "2 8" "1 8" "1 6"; do \
	  set -- $$c; \
	  echo "FRAC=$$1 BIN_W=$$2"; \
	  $(IVERILOG) -Ptb_m1.FRAC=$$1 -Ptb_m1.BIN_W=$$2 -o s.vvp $(RTL) sim/tb_m1.v && $(VVP) s.vvp | grep -E "FAIL|ALL"; \
	done

# M2: UART auto-baud + framing
m2:
	$(IVERILOG) -o sim.vvp $(RTL) sim/tb_m2.v
	$(VVP) sim.vvp

# M3: SPI + I2C detection
m3:
	$(IVERILOG) -o sim.vvp $(RTL) sim/tb_m3.v
	$(VVP) sim.vvp

# M4: Fingerprint matching + ranked output
m4:
	$(IVERILOG) -o sim.vvp $(RTL) sim/tb_m4.v
	$(VVP) sim.vvp

# M5: Pin-role discovery
m5:
	$(IVERILOG) -o sim.vvp $(RTL) sim/tb_m5.v
	$(VVP) sim.vvp

# M6: Full closed-loop (discovery -> compile -> replay)
m6:
	$(IVERILOG) -o sim.vvp $(RTL) sim/tb_m6.v
	$(VVP) sim.vvp

# M6 simple (discovery only, uses m5_top)
m6_simple:
	$(IVERILOG) -o sim.vvp $(RTL) sim/tb_m6_simple.v
	$(VVP) sim.vvp

# Debug M6 with sequencer monitoring
m6_debug:
	$(IVERILOG) -o sim.vvp $(RTL) sim/tb_m6_debug.v
	$(VVP) sim.vvp

# Test sequencer compiler
test_compiler:
	$(IVERILOG) -o sim.vvp rtl/sequencer_compiler.v rtl/pdis_sequencer.v sim/tb_sequencer.v
	$(VVP) sim.vvp

# Test sequencer
test_sequencer:
	$(IVERILOG) -o sim.vvp rtl/pdis_sequencer.v rtl/sequencer_compiler.v sim/tb_sequencer2.v
	$(VVP) sim.vvp

# PS/2 test
ps2:
	$(IVERILOG) -o sim.vvp $(PS2_RTL) sim/tb_ps2.v
	$(VVP) sim.vvp

# CAN test
can:
	$(IVERILOG) -o sim.vvp $(RTL) sim/tb_can.v
	$(VVP) sim.vvp

# Quick smoke test (M1 only)
smoke: m1

clean:
	rm -f sim.vvp s.vvp *.vcd *.dump

# Run all tests with timeout
test_all: m1 m2 m3 m4 m5 m6 ps2

# Yosys area estimation (requires yosys installed)
yosys_area:
	@echo "read_verilog -sv $(RTL)" > synth.ys
	@echo "hierarchy -top m6_top" >> synth.ys
	@echo "synth -top m6_top -run coarse" >> synth.ys
	@echo "stat -tech ihp" >> synth.ys
	yosys synth.ys

# Vivado project generation
vivado_proj:
	mkdir -p vivado
	cd vivado && vivado -mode batch -source ../scripts/create_project.tcl

# Help
help:
	@echo "Targets:"
	@echo "  demo        - Discovery, UART echo, and protocol-neutral/host-assisted trace replay simulations"
	@echo "  trace_test  - Capture/replay UART-, SPI-, I2C-like, and unnamed digital traces"
	@echo "  host_trace_test - Compile a CSV trace and replay it through the host SPI/program RAM"
	@echo "  tt_host_test - Verify mode-0 host loading, RUN status, and CPU WAIT timing at the TT wrapper"
	@echo "  emu_config_test - Run a Model Record-generated program through emu_top and mock module transaction"
	@echo "  basys3_loader_test - Verify Basys3 UART firmware WRITE and START framing in RTL"
	@echo "  pcm5102_i2s_test - Generate and simulate PCM5102A BCK/LCK/DIN emulator firmware"
	@echo "  disc        - Run A1/A2/A3 + C4 discovery testbenches (iverilog)"
	@echo "  hc_test     - Run Hardcaml-native tests (dune runtest)"
	@echo "  mutate      - Run M1 mutation testing (B2)"
	@echo "  nco_test    - Verify 24-bit NCO tuning words & B1/C3 Python tests"
	@echo "  m1..m6      - Legacy milestone tests"
	@echo "  clean       - Remove build artifacts"

disc:
	$(IVERILOG) -o /tmp/tb_a1_a2.vvp sim/tb_disc_a1_a2.v rtl/gen/async_framer.v rtl/gen/clock_infer.v && $(VVP) /tmp/tb_a1_a2.vvp
	$(IVERILOG) -o /tmp/tb_a3.vvp sim/tb_disc_a3.v rtl/gen/clock_infer.v rtl/gen/pin_role_infer.v && $(VVP) /tmp/tb_a3.vvp
	$(IVERILOG) -Irtl -o /tmp/tb_c4.vvp sim/tb_c4_closed_loop.v rtl/emu_top.v rtl/cpu_core.v rtl/timer_coproc.v rtl/pin_matrix.v rtl/host_if.v rtl/prog_ram.v rtl/disc_top.v rtl/histogram.v rtl/peak_detect.v rtl/gen/edge_interval.v rtl/gen/log_bucket.v rtl/gen/async_framer.v rtl/gen/clock_infer.v rtl/gen/pin_role_infer.v && $(VVP) /tmp/tb_c4.vvp

hc_test:
	cd hc_test && dune runtest

mutate:
	python3 scripts/mutate.py --suite m1

nco_test:
	python3 scripts/nco_tuning.py --test
	python3 ref/model_record.py --test
	python3 ref/trace_gen.py --test
	python3 scripts/model_to_config.py --test
	python3 scripts/test_asm.py

emu_config_test:
	python3 scripts/model_to_config.py --demo-uart --transaction --program-mem-out /tmp/emu_generated_program.mem --program-bin-out /tmp/emu_generated_program.bin > /tmp/emu_generated_config.json
	python3 -c 'from pathlib import Path; b = Path("/tmp/emu_generated_program.bin").read_bytes(); assert b and len(b) % 2 == 0 and b[-2:] == bytes([255, 255])'
	$(IVERILOG) -DSYNTHESIS -o /tmp/tb_emu_generated_config.vvp sim/tb_emu_generated_config.v rtl/emu_top.v rtl/cpu_core.v rtl/timer_coproc.v rtl/pin_matrix.v rtl/host_if.v rtl/prog_ram.v rtl/disc_top.v rtl/histogram.v rtl/peak_detect.v rtl/gen/edge_interval.v rtl/gen/log_bucket.v rtl/gen/async_framer.v rtl/gen/clock_infer.v rtl/gen/pin_role_infer.v
	$(VVP) /tmp/tb_emu_generated_config.vvp +program=/tmp/emu_generated_program.mem

basys3_loader_test:
	$(IVERILOG) -DSYNTHESIS -o /tmp/tb_basys3_uart_loader.vvp sim/tb_basys3_uart_loader.v fpga/basys3/i2s_capture.v fpga/basys3/basys3_protocol_emu.v rtl/emu_top.v rtl/cpu_core.v rtl/timer_coproc.v rtl/pin_matrix.v rtl/host_if.v rtl/prog_ram.v rtl/disc_top.v rtl/histogram.v rtl/peak_detect.v rtl/gen/edge_interval.v rtl/gen/log_bucket.v rtl/gen/async_framer.v rtl/gen/clock_infer.v rtl/gen/pin_role_infer.v
	$(VVP) /tmp/tb_basys3_uart_loader.vvp

pcm5102_i2s_test:
	python3 scripts/pcm5102_i2s.py --test
	python3 scripts/pcm5102_i2s.py --program-mem-out /tmp/pcm5102_i2s.mem --program-bin-out /tmp/pcm5102_i2s.bin --json-out /tmp/pcm5102_i2s.json > /dev/null
	python3 scripts/asm.py firmware/pcm5102_i2s.s -o /tmp/pcm5102_asm.bin
	cmp /tmp/pcm5102_asm.bin /tmp/pcm5102_i2s.bin
	$(IVERILOG) -DSYNTHESIS -o /tmp/tb_pcm5102_i2s.vvp sim/tb_pcm5102_i2s.v rtl/emu_top.v rtl/cpu_core.v rtl/timer_coproc.v rtl/pin_matrix.v rtl/host_if.v rtl/prog_ram.v rtl/disc_top.v rtl/histogram.v rtl/peak_detect.v rtl/gen/edge_interval.v rtl/gen/log_bucket.v rtl/gen/async_framer.v rtl/gen/clock_infer.v rtl/gen/pin_role_infer.v
	$(VVP) /tmp/tb_pcm5102_i2s.vvp +program=/tmp/pcm5102_i2s.mem

trace_test:
	$(IVERILOG) -o /tmp/tb_trace_capture_replay.vvp rtl/trace_capture_replay.v sim/tb_trace_capture_replay.v
	$(VVP) /tmp/tb_trace_capture_replay.vvp

host_trace_test:
	python3 scripts/trace_to_program.py sim/host_trace_fixture.csv --end-cycle 300 --output /tmp/host_trace_program.json --frames-mem /tmp/host_trace_frames.mem
	python3 scripts/trace_to_program.py --test
	$(IVERILOG) -DSYNTHESIS -o /tmp/tb_host_trace_replay.vvp sim/tb_host_trace_replay.v rtl/host_trace_replay.v rtl/host_trace_player.v rtl/host_if.v rtl/prog_ram.v
	$(VVP) /tmp/tb_host_trace_replay.vvp +frames=/tmp/host_trace_frames.mem

tt_host_test:
	@set -e; for tco in 0.0 2.0 5.0; do \
	  $(IVERILOG) -DSYNTHESIS -Ptb_tt_hostspi.TCO=$$tco -o /tmp/tb_tt_hostspi_$$tco.vvp sim/tb_tt_hostspi.v $(TT_TOP_RTL); \
	  $(VVP) /tmp/tb_tt_hostspi_$$tco.vvp; \
	done
	$(IVERILOG) -DSYNTHESIS -o /tmp/tb_tt_wait.vvp sim/tb_tt_wait.v $(TT_TOP_RTL)
	$(VVP) /tmp/tb_tt_wait.vvp

demo:
	python3 scripts/run_demo.py

stress:
	python3 scripts/stress_test.py

formal:
	cd formal && sby -f histogram.sby && sby -f pin_matrix.sby && sby -f host_if.sby

tt_sim:
	$(IVERILOG) -Irtl -o /tmp/tb_tt_ihp.vvp sim/tb_tt_ihp.v $(TT_TOP_RTL) && $(VVP) /tmp/tb_tt_ihp.vvp

# Exercise the board capture command and UART Model Record response.
basys3_discovery_test:
	$(IVERILOG) -DSYNTHESIS -o /tmp/tb_basys3_discovery.vvp sim/tb_basys3_discovery.v fpga/basys3/i2s_capture.v fpga/basys3/basys3_protocol_emu.v rtl/emu_top.v rtl/cpu_core.v rtl/timer_coproc.v rtl/pin_matrix.v rtl/host_if.v rtl/prog_ram.v rtl/disc_top.v rtl/histogram.v rtl/peak_detect.v rtl/gen/edge_interval.v rtl/gen/log_bucket.v rtl/gen/async_framer.v rtl/gen/clock_infer.v rtl/gen/pin_role_infer.v
	$(VVP) /tmp/tb_basys3_discovery.vvp +record=/tmp/basys3_discovered_words.txt
	python3 scripts/model_to_config.py --words $$(cat /tmp/basys3_discovered_words.txt) --program-bin-out /tmp/basys3_discovered.bin > /tmp/basys3_discovered_config.json

# Capture a real RTL-generated I2S stream, infer its framing, compile and replay.
i2s_discovery_replay_test:
	python3 -B scripts/test_i2s_discover_replay.py
	python3 -B scripts/pcm5102_i2s.py --program-mem-out /tmp/pcm5102_i2s.mem > /dev/null
	$(IVERILOG) -DSYNTHESIS -o /tmp/tb_i2s_capture.vvp sim/tb_i2s_capture.v fpga/basys3/i2s_capture.v $(filter-out rtl/tt_um_protocol_emu.v,$(TT_TOP_RTL))
	$(VVP) /tmp/tb_i2s_capture.vvp +program=/tmp/pcm5102_i2s.mem +capture=/tmp/i2s_capture.json
	python3 -B scripts/i2s_discover_replay.py --capture-file /tmp/i2s_capture.json --tone-hz 440 --program-mem-out /tmp/i2s_replay.mem --program-bin-out /tmp/i2s_replay.bin > /tmp/i2s_analysis.json
	$(IVERILOG) -DSYNTHESIS -o /tmp/tb_i2s_replay.vvp sim/tb_i2s_replay.v $(filter-out rtl/tt_um_protocol_emu.v,$(TT_TOP_RTL))
	$(VVP) /tmp/tb_i2s_replay.vvp +program=/tmp/i2s_replay.mem

basys3_i2s_uart_test:
	$(IVERILOG) -DSYNTHESIS -o /tmp/tb_basys3_i2s_uart.vvp sim/tb_basys3_i2s_uart.v fpga/basys3/i2s_capture.v fpga/basys3/basys3_protocol_emu.v $(filter-out rtl/tt_um_protocol_emu.v,$(TT_TOP_RTL))
	$(VVP) /tmp/tb_basys3_i2s_uart.vvp
