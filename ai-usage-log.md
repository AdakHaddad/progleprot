# ai-usage-log.md — How AI tools were used

Competition rule: entrants must describe AI usage in the write-up. Append an entry after every AI-assisted task. Be specific and honest, including what was wrong.

| Date | Track / task | Tool | What it produced | What the human reviewed or changed | Outcome |
|---|---|---|---|---|---|
| 2026-12-07 | Planning, M1/M2 UART discovery RTL + testbenches + noise suite | Claude (chat) | edge_interval, log_bucket, histogram, peak_detect, uart_framer, m2_top, tb_m1, tb_m2, tb_m2_noise; plan/architecture/verification docs | (fill in: reviewed? run locally?) | Simulation passes; found and fixed 5 design flaws via noise tests |
| 2026-12-10 | G0, H1, H2 (model-record.md + Hardcaml spike) | Antigravity | model-record.md (128-bit 8x16b record + event stream + hist port); hc/ (hello_counter, edge_interval, log_bucket, gen_verilog, opam.export); rtl/gen/*.v; hc_test/test_m1_hc.ml | (pending human review) | tb_m1 passes on Hardcaml-generated edge_interval + log_bucket; hc_test 65536-input log_bucket & edge_interval pass |
| 2026-12-10 | D1, D2 prep, C3 helper (Basys3 CMD 0x03, NCO script, doc updates) | Antigravity | fpga/basys3/basys3_protocol_emu.v CMD 0x03 UART readout; scripts/nco_tuning.py + --test; updated architecture.md & PROJECT_SUMMARY.md | (pending human review) | Basys3 CMD 0x03 sim passes; nco_tuning.py --test passes (all 10 presets <= 1.49 Hz) |
| 2026-12-10 | B1, B2, C3 (ref model, trace gen, mutation script, model-to-config) | Antigravity | ref/model_record.py, ref/trace_gen.py, scripts/mutate.py, scripts/model_to_config.py | (pending human review) | B1 & C3 self-tests pass; B2 M1 mutation runner executed |
| 2026-12-10 | A1, A2 (async_framer + clock_infer in Hardcaml + Verilog tests) | Antigravity | hc/async_framer.ml, hc/clock_infer.ml, rtl/gen/async_framer.v, rtl/gen/clock_infer.v, hc_test/test_a1_a2_hc.ml, sim/tb_disc_a1_a2.v | (pending human review) | hc_test (8N1, 9N2, 7E1, SPI CPHA=0/1) & iverilog tb_disc_a1_a2 ALL TESTS PASSED |
| 2026-12-10 | A3 (pin_role_infer + Model Record assembler in Hardcaml + Verilog tests) | Antigravity | hc/pin_role_infer.ml, rtl/gen/pin_role_infer.v, hc_test/test_a3_hc.ml, sim/tb_disc_a3.v | (pending human review) | hc_test (SPI, UART, unknown) & iverilog tb_disc_a3 ALL TESTS PASSED |
| 2026-12-10 | C4 (disc_top integration into emu_top + emu_top_ihp + closed-loop sim) | Antigravity | rtl/disc_top.v, updated emu_top.v & emu_top_ihp.v, sim/tb_c4_closed_loop.v | (pending human review) | tb_c4_closed_loop passes: UART 3 frames @ 100 cyc/bit -> MR[0..7] read via dbg_reg_idx[8..15] |
| 2026-12-10 | D3, D2/TT prep (make demo, build_vivado.tcl, info.yaml) | Antigravity | scripts/run_demo.py, updated Makefile, fpga/basys3/build_vivado.tcl, info.yaml | (pending human review) | make demo, make disc, make nco_test pass end-to-end |
| 2026-12-10 | TT wrapper (tt_um_protocol_emu -> emu_top_ihp + IHP SRAM + disc_top) | Antigravity | updated rtl/tt_um_protocol_emu.v, info.yaml, Makefile (tt_sim), sim/tb_tt_ihp.v | (pending human review) | tb_tt_ihp passes with RM_IHPSG13_1P_1024x16_c2_bm_bist (uio_oe=0x78, disc_valid=1) |
| 2026-12-20 | TT GitHub Actions CI prep (src/project.v, info.yaml, test/ cocotb) | Antigravity | src/project.v, info.yaml, test/sram_sim_model.v, test/Makefile, test/test.py | (pending human review) | iverilog -g2012 -Isrc test/sram_sim_model.v src/project.v test/tb.v compiles & runs cleanly |
| 2026-12-20 | Fix Verilator.Lint SRAM error for ihp-sg13cmos5l | Antigravity | rtl/emu_top.v (PROG_ADDR_W), rtl/tt_um_protocol_emu.v (emu_top PROG_DEPTH=128), src/project.v, info.yaml, test/Makefile | (pending human review) | TT CI sim & make demo pass with zero SRAM blackbox deps |
| 2026-12-20 | Fix YosysSynthChecks multi-driver & latch errors | Antigravity | rtl/timer_coproc.v (merge ev_status clear into single always block), rtl/pin_matrix.v (remove shared loop var i from pull_data_reg) | (pending human review) | TT CI sim & make demo pass |

## Notes to include in the write-up
- Where AI output was wrong and how it was caught (e.g. wrong NCO tuning words in PROJECT_SUMMARY.md were found by recomputing against the stated formula)
- How agent-written tests were validated (mutation, injected bugs)
- What was NOT delegated (TT flow decisions, hardware demo, final review)
