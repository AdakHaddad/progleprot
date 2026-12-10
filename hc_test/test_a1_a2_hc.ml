open! Core
open Hardcaml
open Hc_blocks

let test_async_framer () =
  let module Sim = Cyclesim.With_interface (Async_framer.I) (Async_framer.O) in
  let sim = Sim.create (Async_framer.create (Scope.create ())) in
  let i = Cyclesim.inputs sim in
  let o = Cyclesim.outputs sim in
  let reset () =
    i.rst_n := Bits.gnd;
    i.signal_in := Bits.vdd;
    i.clear := Bits.gnd;
    i.bit_period := Bits.of_int ~width:16 20;
    i.word_bits_m1 := Bits.of_int ~width:4 7;
    i.parity_en := Bits.gnd;
    i.parity_odd := Bits.gnd;
    i.stop_bits_2 := Bits.gnd;
    i.msb_first := Bits.gnd;
    Cyclesim.cycle sim;
    i.rst_n := Bits.vdd;
    for _ = 1 to 10 do
      Cyclesim.cycle sim
    done
  in
  let send_frame ~bit_period ~word_bits ~parity_en ~parity_odd ~stop2 ~msb word =
    let words = ref [] in
    let errs = ref 0 in
    let drive bit cycles =
      i.signal_in := if bit = 1 then Bits.vdd else Bits.gnd;
      for _ = 1 to cycles do
        Cyclesim.cycle sim;
        if Bits.to_bool !(o.word_valid)
        then words := Bits.to_int !(o.word_data) :: !words;
        if Bits.to_bool !(o.frame_err) then incr errs
      done
    in
    drive 0 bit_period;
    let ones_cnt = ref 0 in
    for idx = 0 to word_bits - 1 do
      let b_idx = if msb then word_bits - 1 - idx else idx in
      let b = (word lsr b_idx) land 1 in
      ones_cnt := !ones_cnt + b;
      drive b bit_period
    done;
    if parity_en
    then (
      let p = (!ones_cnt land 1) lxor (if parity_odd then 1 else 0) in
      drive p bit_period);
    drive 1 (bit_period * (if stop2 then 2 else 1));
    drive 1 bit_period;
    List.rev !words, !errs
  in
  (* 1. UART 8N1 *)
  reset ();
  let w1, e1 =
    send_frame
      ~bit_period:20
      ~word_bits:8
      ~parity_en:false
      ~parity_odd:false
      ~stop2:false
      ~msb:false
      0xA5
  in
  assert (e1 = 0 && Poly.(w1 = [ 0xA5 ]));
  (* 2. Non-standard 9N2 *)
  reset ();
  i.word_bits_m1 := Bits.of_int ~width:4 8;
  i.stop_bits_2 := Bits.vdd;
  let w2, e2 =
    send_frame
      ~bit_period:20
      ~word_bits:9
      ~parity_en:false
      ~parity_odd:false
      ~stop2:true
      ~msb:false
      0x15A
  in
  assert (e2 = 0 && Poly.(w2 = [ 0x15A ]));
  (* 3. 7E1 *)
  reset ();
  i.word_bits_m1 := Bits.of_int ~width:4 6;
  i.parity_en := Bits.vdd;
  let w3, e3 =
    send_frame
      ~bit_period:20
      ~word_bits:7
      ~parity_en:true
      ~parity_odd:false
      ~stop2:false
      ~msb:false
      0x53
  in
  assert (e3 = 0 && Poly.(w3 = [ 0x53 ]));
  printf "PASS hc_test A1 async_framer: 8N1 (0xA5), 9N2 (0x15A), and 7E1 (0x53) decoded\n"
;;

let test_clock_infer () =
  let module Sim = Cyclesim.With_interface (Clock_infer.I) (Clock_infer.O) in
  let sim = Sim.create (Clock_infer.create (Scope.create ())) in
  let i = Cyclesim.inputs sim in
  let o = Cyclesim.outputs sim in
  let run_spi ~cpha =
    i.rst_n := Bits.vdd;
    i.pins_in := Bits.zero 8;
    i.clear := Bits.vdd;
    i.eval_start := Bits.gnd;
    Cyclesim.cycle sim;
    i.clear := Bits.gnd;
    (* Pin 2 = SCK, Pin 5 = MOSI, Pin 7 = CS_N *)
    let pack sck mosi cs_n = (sck lsl 2) lor (mosi lsl 5) lor (cs_n lsl 7) in
    let step v cyc =
      i.pins_in := Bits.of_int ~width:8 v;
      for _ = 1 to cyc do
        Cyclesim.cycle sim
      done
    in
    step (pack 0 0 1) 10;
    let byte_val = 0xB4 in
    for b = 7 downto 0 do
      let bit = (byte_val lsr b) land 1 in
      if cpha = 0
      then (
        step (pack 0 bit 0) 6;
        step (pack 1 bit 0) 6)
      else (
        step (pack 1 bit 0) 6;
        step (pack 0 bit 0) 6)
    done;
    step (pack 0 0 1) 10;
    i.eval_start := Bits.vdd;
    Cyclesim.cycle sim;
    i.eval_start := Bits.gnd;
    Cyclesim.cycle sim;
    ( Bits.to_bool !(o.valid)
    , Bits.to_int !(o.clk_pin)
    , Bits.to_int !(o.sample_edge)
    , Bits.to_bool !(o.ambig_clk)
    , Bits.to_int !(o.active_pins) )
  in
  let v0, clk0, edge0, amb0, act0 = run_spi ~cpha:0 in
  if not (v0 && clk0 = 2 && edge0 = 0 && (not amb0) && act0 = 0b10100100)
  then
    failwithf
      "cpha=0 mismatch: valid=%b clk=%d edge=%d amb=%b act=0x%02x"
      v0
      clk0
      edge0
      amb0
      act0
      ();
  let v1, clk1, edge1, amb1, _ = run_spi ~cpha:1 in
  if not (v1 && clk1 = 2 && edge1 = 1 && not amb1)
  then
    failwithf "cpha=1 mismatch: valid=%b clk=%d edge=%d amb=%b" v1 clk1 edge1 amb1 ();
  printf "PASS hc_test A2 clock_infer: pin=2, CPHA=0->rise, CPHA=1->fall, active=0xA4\n"
;;

let () =
  test_async_framer ();
  test_clock_infer ()
;;
