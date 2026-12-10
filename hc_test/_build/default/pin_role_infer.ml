# 1 "/home/muqtada/Documents/progleprot/hc_test/../hc/pin_role_infer.ml"
open! Core
open Hardcaml
open Signal

module I = struct
  type 'a t =
    { clk : 'a
    ; rst_n : 'a
    ; clear : 'a
    ; eval_start : 'a
    ; pins_in : 'a [@bits 8]
    ; (* From A2 clock_infer *)
      ci_valid : 'a
    ; ci_clk_pin : 'a [@bits 3]
    ; ci_sample_edge : 'a
    ; ci_ambig_clk : 'a
    ; ci_ambig_edge : 'a
    ; ci_active_pins : 'a [@bits 8]
    ; (* From M1/M2 *)
      bit_period_cycles : 'a [@bits 16]
    ; (* From A1 async_framer *)
      af_frames_ok : 'a [@bits 8]
    ; af_frames_err : 'a [@bits 8]
    ; (* Model Record read port (Words 0..7) *)
      mr_rd_idx : 'a [@bits 3]
    }
  [@@deriving hardcaml]
end

module O = struct
  type 'a t =
    { done_ : 'a [@rtlname "done"]
    ; valid : 'a
    ; unknown : 'a
    ; link_class : 'a [@bits 2]
    ; confidence : 'a [@bits 4]
    ; ambig_flags : 'a [@bits 8]
    ; pin_clk : 'a [@bits 4]
    ; pin_tx_mosi : 'a [@bits 4]
    ; pin_rx_miso : 'a [@bits 4]
    ; pin_sel : 'a [@bits 4]
    ; sel_active_high : 'a
    ; n_data_pins : 'a [@bits 3]
    ; mr_rd_data : 'a [@bits 16]
    }
  [@@deriving hardcaml]
end

let create _scope (i : _ I.t) =
  let spec =
    Reg_spec.create ~clock:i.clk ~reset:(~: (i.rst_n)) ()
    |> Reg_spec.override ~reset_edge:Edge.Falling ~reset:i.rst_n
  in
  let open Always in
  let sync_q = Variable.reg spec ~width:8 in
  let sync_qq = Variable.reg spec ~width:8 in
  let prev = Variable.reg spec ~width:8 in

  let edge_cnt = Array.init 8 ~f:(fun _ -> Variable.reg spec ~width:12) in
  let any_edge_when_low = Array.init 8 ~f:(fun _ -> Variable.reg spec ~width:12) in
  let any_edge_when_high = Array.init 8 ~f:(fun _ -> Variable.reg spec ~width:12) in

  let done_ = Variable.reg spec ~width:1 in
  let valid = Variable.reg spec ~width:1 in
  let unknown = Variable.reg spec ~width:1 in
  let link_class = Variable.reg spec ~width:2 in
  let confidence = Variable.reg spec ~width:4 in
  let ambig_flags = Variable.reg spec ~width:8 in
  let pin_clk = Variable.reg spec ~width:4 in
  let pin_tx_mosi = Variable.reg spec ~width:4 in
  let pin_rx_miso = Variable.reg spec ~width:4 in
  let pin_sel = Variable.reg spec ~width:4 in
  let sel_active_high = Variable.reg spec ~width:1 in
  let n_data_pins = Variable.reg spec ~width:3 in
  let mr_words = Array.init 8 ~f:(fun _ -> Variable.reg spec ~width:16) in

  let pin_edge = sync_qq.value ^: prev.value in
  let any_edge = pin_edge <>:. 0 in
  let sat_inc (v : Variable.t) =
    when_ (v.value <>: ones 12) [ v <-- v.value +:. 1 ]
  in

  (* Popcount of 8-bit signal *)
  let popcount8 x =
    List.init 8 ~f:(fun b -> uresize (bit x b) 4)
    |> List.reduce_exn ~f:( +: )
  in

  (* Find select pin candidate: active pin != clk_pin with fewer edges than max/2
     and asymmetric activity (other pins toggle mostly when this pin is low OR high) *)
  let sel_cand, sel_hi_cand =
    let found = ref gnd in
    let idx = ref (zero 3) in
    let hi = ref gnd in
    for p = 0 to 7 do
      let p_sig = of_int ~width:3 p in
      let is_active = bit i.ci_active_pins p in
      let not_clk = ~: (i.ci_valid) |: (p_sig <>: i.ci_clk_pin) in
      let low_c = any_edge_when_low.(p).value in
      let high_c = any_edge_when_high.(p).value in
      let active_low_sel = (low_c >=:. 4) &: (sll high_c 2 <=: low_c) in
      let active_high_sel = (high_c >=:. 4) &: (sll low_c 2 <=: high_c) in
      let is_sel =
        is_active &: not_clk &: (edge_cnt.(p).value >=:. 2)
        &: (active_low_sel |: active_high_sel)
      in
      let take = ~: !found &: is_sel in
      found := !found |: is_sel;
      idx := mux2 take p_sig !idx;
      hi := mux2 take active_high_sel !hi
    done;
    mux2 !found (vdd @: !idx) (zero 4), !hi
  in

  (* Data pins: active pins excluding clk_pin (if clocked) and sel_pin (if found) *)
  let total_active = popcount8 i.ci_active_pins in
  let is_clocked = i.ci_valid &: ~: (i.ci_ambig_clk) &: (total_active >=:. 2) in
  let is_async = ~: is_clocked &: (i.af_frames_ok >:. 0) &: (i.af_frames_ok >=: i.af_frames_err) in

  let clk_mask =
    mux2 is_clocked (log_shift sll (of_int ~width:8 1) i.ci_clk_pin) (zero 8)
  in
  let sel_mask =
    mux2 (bit sel_cand 3) (log_shift sll (of_int ~width:8 1) (select sel_cand 2 0)) (zero 8)
  in
  let data_mask = i.ci_active_pins &: ~: clk_mask &: ~: sel_mask in

  (* First two set bits in data_mask *)
  let first_data, second_data =
    let f1 = ref gnd in
    let i1 = ref (zero 3) in
    let f2 = ref gnd in
    let i2 = ref (zero 3) in
    for p = 0 to 7 do
      let b = bit data_mask p in
      let p_sig = of_int ~width:3 p in
      let take1 = ~: !f1 &: b in
      let take2 = !f1 &: ~: !f2 &: b in
      i1 := mux2 take1 p_sig !i1;
      i2 := mux2 take2 p_sig !i2;
      f2 := !f2 |: take2;
      f1 := !f1 |: b
    done;
    mux2 !f1 (vdd @: !i1) (zero 4), mux2 !f2 (vdd @: !i2) (zero 4)
  in
  let data_cnt = select (popcount8 data_mask) 2 0 in

  (* Next-state combinational values for eval_start *)
  let next_link_class =
    mux2 is_clocked (of_int ~width:2 2) (mux2 is_async (of_int ~width:2 1) (zero 2))
  in
  let next_unknown = next_link_class ==:. 0 in
  let ambig_pin_role =
    (is_async &: (data_cnt >:. 1)) |: (data_cnt >:. 2)
  in
  let next_ambig =
    (uresize i.ci_ambig_clk 8)
    |: sll (uresize i.ci_ambig_edge 8) 2
    |: sll (uresize ambig_pin_role 8) 3
  in
  let next_conf =
    mux2 next_unknown (of_int ~width:4 2)
      (mux2 (next_ambig <>:. 0) (of_int ~width:4 9) (of_int ~width:4 15))
  in
  let next_pin_clk = mux2 is_clocked (vdd @: i.ci_clk_pin) (zero 4) in
  let next_pin_sel = mux2 is_clocked sel_cand (zero 4) in
  let next_sel_hi = mux2 is_clocked sel_hi_cand gnd in

  let w0 = vdd @: next_unknown @: next_link_class @: next_conf @: next_ambig in
  let w1 = i.bit_period_cycles in
  let w2 = zero 16 in
  let w3 =
    zero 2
    @: zero 4
    @: gnd
    @: mux2 is_clocked i.ci_sample_edge gnd
    @: of_int ~width:4 7
    @: zero 2
    @: gnd
    @: is_clocked
  in
  let w4 = next_pin_clk @: first_data @: second_data @: next_pin_sel in
  let w5 = i.ci_active_pins @: next_sel_hi @: data_cnt @: zero 4 in
  let w6 = zero 16 in
  let w7 = i.af_frames_ok @: zero 8 in

  compile
    [ sync_q <-- i.pins_in
    ; sync_qq <-- sync_q.value
    ; prev <-- sync_qq.value
    ; done_ <-- gnd
    ; if_
        i.clear
        (List.concat
           [ Array.to_list (Array.map edge_cnt ~f:(fun v -> v <-- zero 12))
           ; Array.to_list (Array.map any_edge_when_low ~f:(fun v -> v <-- zero 12))
           ; Array.to_list (Array.map any_edge_when_high ~f:(fun v -> v <-- zero 12))
           ; Array.to_list (Array.map mr_words ~f:(fun v -> v <-- zero 16))
           ; [ valid <-- gnd
             ; unknown <-- vdd
             ; link_class <-- zero 2
             ; confidence <-- zero 4
             ; ambig_flags <-- zero 8
             ; pin_clk <-- zero 4
             ; pin_tx_mosi <-- zero 4
             ; pin_rx_miso <-- zero 4
             ; pin_sel <-- zero 4
             ; sel_active_high <-- gnd
             ; n_data_pins <-- zero 3
             ]
           ])
        (List.concat
           [ List.init 8 ~f:(fun p ->
               let other_edge =
                 (pin_edge &: ~: (of_int ~width:8 (1 lsl p))) <>:. 0
               in
               proc
                 [ when_ (bit pin_edge p) [ sat_inc edge_cnt.(p) ]
                 ; when_ (any_edge &: other_edge &: ~: (bit sync_qq.value p))
                     [ sat_inc any_edge_when_low.(p) ]
                 ; when_ (any_edge &: other_edge &: bit sync_qq.value p)
                     [ sat_inc any_edge_when_high.(p) ]
                 ])
           ; [ when_
                 i.eval_start
                 [ done_ <-- vdd
                 ; valid <-- vdd
                 ; unknown <-- next_unknown
                 ; link_class <-- next_link_class
                 ; confidence <-- next_conf
                 ; ambig_flags <-- next_ambig
                 ; pin_clk <-- next_pin_clk
                 ; pin_tx_mosi <-- first_data
                 ; pin_rx_miso <-- second_data
                 ; pin_sel <-- next_pin_sel
                 ; sel_active_high <-- next_sel_hi
                 ; n_data_pins <-- data_cnt
                 ; mr_words.(0) <-- w0
                 ; mr_words.(1) <-- w1
                 ; mr_words.(2) <-- w2
                 ; mr_words.(3) <-- w3
                 ; mr_words.(4) <-- w4
                 ; mr_words.(5) <-- w5
                 ; mr_words.(6) <-- w6
                 ; mr_words.(7) <-- w7
                 ]
             ]
           ])
    ];
  let mr_rd_data =
    mux i.mr_rd_idx (Array.to_list (Array.map mr_words ~f:(fun v -> v.value)))
  in
  { O.done_ = done_.value
  ; valid = valid.value
  ; unknown = unknown.value
  ; link_class = link_class.value
  ; confidence = confidence.value
  ; ambig_flags = ambig_flags.value
  ; pin_clk = pin_clk.value
  ; pin_tx_mosi = pin_tx_mosi.value
  ; pin_rx_miso = pin_rx_miso.value
  ; pin_sel = pin_sel.value
  ; sel_active_high = sel_active_high.value
  ; n_data_pins = n_data_pins.value
  ; mr_rd_data
  }
;;

let circuit () =
  let module C = Circuit.With_interface (I) (O) in
  C.create_exn ~name:"pin_role_infer" (create (Scope.create ()))
;;
