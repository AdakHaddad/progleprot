# Vivado TCL Script for Basys3 Protocol Emulator Demo
# Run in Vivado TCL Console: source build_vivado.tcl

set project_dir ./basys3_proto_emu
if {$argc > 0} {
    set project_dir [lindex $argv 0]
}
create_project -force basys3_proto_emu $project_dir -part xc7a35tcpg236-1

# Add sources (uart_rx/uart_tx are embedded in basys3_protocol_emu.v)
add_files -norecurse \
    ../../rtl/emu_top.v \
    ../../rtl/cpu_core.v \
    ../../rtl/timer_coproc.v \
    ../../rtl/pin_matrix.v \
    ../../rtl/host_if.v \
    ../../rtl/prog_ram.v \
    ../../rtl/disc_top.v \
    ../../rtl/histogram.v \
    ../../rtl/peak_detect.v \
    ../../rtl/gen/edge_interval.v \
    ../../rtl/gen/log_bucket.v \
    ../../rtl/gen/async_framer.v \
    ../../rtl/gen/clock_infer.v \
    ../../rtl/gen/pin_role_infer.v \
    ./i2s_capture.v \
    ./basys3_protocol_emu.v \
    ./axi_lite_wrapper.v

# Add constraints
add_files -fileset constrs_1 -norecurse ./basys3.xdc

# Set top module
set_property top basys3_protocol_emu [current_fileset]

# Synthesis settings
set_property strategy Flow_AreaOptimized_medium [get_runs synth_1]

# Implementation settings  
# Use the default implementation strategy unless explicitly overridden.
if {[info exists ::env(BASYS3_IMPL_STRATEGY)]} {
    set_property strategy $::env(BASYS3_IMPL_STRATEGY) [get_runs impl_1]
}

# Generate bitstream
launch_runs synth_1 -jobs 4
wait_on_run synth_1

launch_runs impl_1 -jobs 4
wait_on_run impl_1

# wait_on_run closes the run's design context in batch mode. Reopen the routed
# implementation checkpoint before writing the bitstream and reports.
open_run impl_1

# A generated bitstream is not evidence of timing closure.
set setup_paths [get_timing_paths -quiet -setup -max_paths 1]
if {[llength $setup_paths] && [get_property SLACK $setup_paths] < 0} {
    report_timing_summary -file [file join $project_dir timing_failed.txt]
    error "Setup timing failed. Inspect timing_failed.txt before programming."
}

write_bitstream -force [file join $project_dir basys3_proto_emu.runs impl_1 basys3_protocol_emu.bit]

# Report utilization
report_utilization -file [file join $project_dir utilization.txt]

# Report timing
report_timing_summary -file [file join $project_dir timing.txt]

puts "Build complete! Bitstream at basys3_proto_emu.runs/impl_1/basys3_protocol_emu.bit"
