open! Core
open Hardcaml
open Hc_blocks

module LB = Log_bucket.Make (struct
    let w = 16
    let frac = 1
  end)

module EI = Edge_interval.Make (struct
    let cnt_w = 16
  end)

let ref_log_bucket ~w ~frac x =
  if x = 0
  then 0
  else (
    let msb = ref 0 in
    for b = 0 to w - 1 do
      if (x lsr b) land 1 = 1 then msb := b
    done;
    let m = !msb in
    let shifted = if m >= frac then x lsr (m - frac) else x lsl (frac - m) in
    (m lsl frac) lor (shifted land ((1 lsl frac) - 1)))
;;

let test_log_bucket_exhaustive () =
  let module Sim = Cyclesim.With_interface (LB.I) (LB.O) in
  let sim = Sim.create (LB.create (Scope.create ())) in
  let i = Cyclesim.inputs sim in
  let o = Cyclesim.outputs sim in
  let prev = ref 0 in
  for x = 0 to 65535 do
    i.x := Bits.of_int ~width:16 x;
    Cyclesim.cycle sim;
    let got = Bits.to_int !(o.idx) in
    let exp = ref_log_bucket ~w:16 ~frac:1 x in
    if got <> exp
    then failwithf "log_bucket(%d): got %d expected %d" x got exp ();
    if x > 0 && got < !prev
    then failwithf "log_bucket(%d): non-monotonic %d < %d" x got !prev ();
    prev := got
  done;
  printf "PASS hc_test log_bucket: all 65536 inputs match reference & monotonic\n"
;;

let test_edge_interval_basic () =
  let module Sim = Cyclesim.With_interface (EI.I) (EI.O) in
  let sim = Sim.create (EI.create (Scope.create ())) in
  let i = Cyclesim.inputs sim in
  let o = Cyclesim.outputs sim in
  i.rst_n := Bits.gnd;
  i.signal_in := Bits.gnd;
  Cyclesim.cycle sim;
  i.rst_n := Bits.vdd;
  let step sig_val =
    i.signal_in := if sig_val then Bits.vdd else Bits.gnd;
    Cyclesim.cycle sim;
    Bits.to_bool !(o.event_valid), Bits.to_int !(o.interval_cycles)
  in
  let events = ref [] in
  for _ = 1 to 3 do
    for _ = 1 to 10 do
      let ev, cyc = step true in
      if ev then events := cyc :: !events
    done;
    for _ = 1 to 10 do
      let ev, cyc = step false in
      if ev then events := cyc :: !events
    done
  done;
  let evs = List.rev !events in
  if List.is_empty evs
  then failwith "edge_interval: expected events, got none";
  List.iter evs ~f:(fun c ->
    if c <> 10 then failwithf "edge_interval: expected 10 cycles, got %d" c ());
  printf "PASS hc_test edge_interval: %d intervals all measured 10 cycles\n" (List.length evs)
;;

let () =
  test_log_bucket_exhaustive ();
  test_edge_interval_basic ()
;;
