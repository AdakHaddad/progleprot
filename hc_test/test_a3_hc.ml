open! Core
open Hardcaml
open Hc_blocks

let () =
  let module CI = Cyclesim.With_interface (Clock_infer.I) (Clock_infer.O) in
  let module PR = Cyclesim.With_interface (Pin_role_infer.I) (Pin_role_infer.O) in
  let sim_ci = CI.create (Clock_infer.create (Scope.create ())) in
  let sim_pr = PR.create (Pin_role_infer.create (Scope.create ())) in
  let ci_i = Cyclesim.inputs sim_ci
  and ci_o = Cyclesim.outputs sim_ci
  and pr_i = Cyclesim.inputs sim_pr
  and pr_o = Cyclesim.outputs sim_pr in

  let clear_all () =
    ci_i.rst_n := Bits.vdd;
    ci_i.clear := Bits.vdd;
    ci_i.eval_start := Bits.gnd;
    ci_i.pins_in := Bits.zero 8;
    pr_i.rst_n := Bits.vdd;
    pr_i.clear := Bits.vdd;
    pr_i.eval_start := Bits.gnd;
    pr_i.pins_in := Bits.zero 8;
    pr_i.bit_period_cycles := Bits.of_int ~width:16 12;
    pr_i.af_frames_ok := Bits.zero 8;
    pr_i.af_frames_err := Bits.zero 8;
    pr_i.mr_rd_idx := Bits.zero 3;
    Cyclesim.cycle sim_ci;
    Cyclesim.cycle sim_pr;
    ci_i.clear := Bits.gnd;
    pr_i.clear := Bits.gnd
  in

  let feed pins cyc =
    let b = Bits.of_int ~width:8 pins in
    ci_i.pins_in := b;
    pr_i.pins_in := b;
    for _ = 1 to cyc do
      Cyclesim.cycle sim_ci;
      Cyclesim.cycle sim_pr
    done
  in

  let eval () =
    ci_i.eval_start := Bits.vdd;
    Cyclesim.cycle sim_ci;
    ci_i.eval_start := Bits.gnd;
    pr_i.ci_valid := !(ci_o.valid);
    pr_i.ci_clk_pin := !(ci_o.clk_pin);
    pr_i.ci_sample_edge := !(ci_o.sample_edge);
    pr_i.ci_ambig_clk := !(ci_o.ambig_clk);
    pr_i.ci_ambig_edge := !(ci_o.ambig_edge);
    pr_i.ci_active_pins := !(ci_o.active_pins);
    pr_i.eval_start := Bits.vdd;
    Cyclesim.cycle sim_pr;
    pr_i.eval_start := Bits.gnd
  in

  (* 1. SPI 3-pin: SCK=pin2, MOSI=pin5, CS_N=pin7 *)
  clear_all ();
  let pack sck mosi cs_n = (sck lsl 2) lor (mosi lsl 5) lor (cs_n lsl 7) in
  feed (pack 0 0 1) 8;
  let data = 0xB4 in
  for b = 7 downto 0 do
    let bit = (data lsr b) land 1 in
    feed (pack 0 bit 0) 6;
    feed (pack 1 bit 0) 6
  done;
  feed (pack 0 0 1) 8;
  eval ();
  assert (Bits.to_bool !(pr_o.valid));
  assert (not (Bits.to_bool !(pr_o.unknown)));
  assert (Bits.to_int !(pr_o.link_class) = 2);
  assert (Bits.to_int !(pr_o.pin_clk) = (0b1000 lor 2));
  assert (Bits.to_int !(pr_o.pin_tx_mosi) = (0b1000 lor 5));
  assert (Bits.to_int !(pr_o.pin_sel) = (0b1000 lor 7));
  assert (not (Bits.to_bool !(pr_o.sel_active_high)));
  (* Check Model Record Word 4 *)
  pr_i.mr_rd_idx := Bits.of_int ~width:3 4;
  Cyclesim.cycle sim_pr;
  let w4 = Bits.to_int !(pr_o.mr_rd_data) in
  assert (w4 = ((0xA lsl 12) lor (0xD lsl 8) lor (0x0 lsl 4) lor 0xF));

  (* 2. Async UART: TX=pin1, frames_ok=4 *)
  clear_all ();
  pr_i.bit_period_cycles := Bits.of_int ~width:16 100;
  pr_i.af_frames_ok := Bits.of_int ~width:8 4;
  feed (1 lsl 1) 10;
  feed 0 10;
  feed (1 lsl 1) 10;
  eval ();
  assert (Bits.to_bool !(pr_o.valid));
  assert (not (Bits.to_bool !(pr_o.unknown)));
  assert (Bits.to_int !(pr_o.link_class) = 1);
  assert (Bits.to_int !(pr_o.pin_tx_mosi) = (0b1000 lor 1));

  (* 3. Unknown signal (no clock, no valid async frames) *)
  clear_all ();
  feed 0 10;
  eval ();
  assert (Bits.to_bool !(pr_o.valid));
  assert (Bits.to_bool !(pr_o.unknown));
  assert (Bits.to_int !(pr_o.link_class) = 0);

  printf "PASS hc_test A3 pin_role_infer: SPI (clk=2,mosi=5,sel=7), UART (tx=1), and unknown verified\n"
;;
