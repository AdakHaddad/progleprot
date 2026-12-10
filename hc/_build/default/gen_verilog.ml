open! Core
open Hardcaml

let rec mkdir_p dir =
  if not (Stdlib.Sys.file_exists dir) then begin
    mkdir_p (Filename.dirname dir);
    Stdlib.Sys.mkdir dir 0o755
  end
;;

module EI16 = Proto_disc.Edge_interval.Make (struct
    let cnt_w = 16
  end)

module LB16_1 = Proto_disc.Log_bucket.Make (struct
    let w = 16
    let frac = 1
  end)

let edge_interval_wrapper =
  {|
// Parameter-compatible wrapper for existing Verilog testbenches (CNT_W=16)
module edge_interval #(
    parameter CNT_W = 16
) (
    input  wire             clk,
    input  wire             rst_n,
    input  wire             signal_in,
    output wire             event_valid,
    output wire [CNT_W-1:0] interval_cycles,
    output wire             idle,
    output wire             level
);
    edge_interval_hc u_hc (
        .clk             (clk),
        .rst_n           (rst_n),
        .signal_in       (signal_in),
        .event_valid     (event_valid),
        .interval_cycles (interval_cycles),
        .idle            (idle),
        .level           (level)
    );
endmodule
|}
;;

let log_bucket_wrapper =
  {|
// Parameter-compatible wrapper for existing Verilog testbenches (W=16, FRAC=1)
module log_bucket #(
    parameter W    = 16,
    parameter FRAC = 1
) (
    input  wire [W-1:0]              x,
    output wire [$clog2(W)+FRAC-1:0] idx
);
    log_bucket_hc u_hc (
        .x   (x),
        .idx (idx)
    );
endmodule
|}
;;

let () =
  let argv = Sys.get_argv () in
  let out_dir =
    if Array.length argv > 1 then argv.(1) else "../rtl/gen"
  in
  mkdir_p out_dir;
  let write_v ?(extra = "") name circuit =
    let path = Filename.concat out_dir (name ^ ".v") in
    Out_channel.with_file path ~f:(fun oc ->
      Rtl.output ~output_mode:(To_channel oc) Verilog circuit;
      Out_channel.output_string oc extra);
    printf "Generated %s\n" path
  in
  write_v "hello_counter" (Proto_disc.Hello_counter.circuit ());
  write_v ~extra:edge_interval_wrapper "edge_interval" (EI16.circuit ());
  write_v ~extra:log_bucket_wrapper "log_bucket" (LB16_1.circuit ());
  write_v "async_framer" (Proto_disc.Async_framer.circuit ());
  write_v "clock_infer" (Proto_disc.Clock_infer.circuit ());
  write_v "pin_role_infer" (Proto_disc.Pin_role_infer.circuit ())
;;
