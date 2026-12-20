/*
 * Protocol Discovery + Emulator Core - Tiny Tapeout IHP wrapper
 * Top-level entry point for Tiny Tapeout (src/project.v)
 */

`default_nettype wire

`include "../rtl/gen/edge_interval.v"
`include "../rtl/gen/log_bucket.v"
`include "../rtl/gen/async_framer.v"
`include "../rtl/gen/clock_infer.v"
`include "../rtl/gen/pin_role_infer.v"
`include "../rtl/histogram.v"
`include "../rtl/peak_detect.v"
`include "../rtl/disc_top.v"
`include "../rtl/cpu_core.v"
`include "../rtl/timer_coproc.v"
`include "../rtl/pin_matrix.v"
`include "../rtl/host_if.v"
`include "../rtl/prog_ram_ihp.v"
`include "../rtl/emu_top_ihp.v"
`include "../rtl/tt_um_protocol_emu.v"
