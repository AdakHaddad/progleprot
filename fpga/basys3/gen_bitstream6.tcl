open_project basys3_proto_emu/basys3_proto_emu.xpr
open_run impl_1
# Allow bitstream generation with unspecified I/O standards and unconstrained pins
set_property SEVERITY {Warning} [get_drc_checks NSTD-1]
set_property SEVERITY {Warning} [get_drc_checks UCIO-1]
write_bitstream -force /home/muqtada/Documents/progleprot/fpga/basys3/basys3_proto_emu/basys3_proto_emu.runs/impl_1/basys3_protocol_emu.bit
exit
