# 1 "/home/muqtada/Documents/progleprot/hc_test/../hc/clock_infer.ml"
open! Core
open Hardcaml
open Signal

module I = struct
  type 'a t =
    { clk : 'a
    ; rst_n : 'a
    ; pins_in : 'a [@bits 8]
    ; clear : 'a
    ; eval_start : 'a
    }
  [@@deriving hardcaml]
end

module O = struct
  type 'a t =
    { done_ : 'a [@rtlname "done"]
    ; valid : 'a
    ; clk_pin : 'a [@bits 3]
    ; sample_edge : 'a (* 0 = rising, 1 = falling *)
    ; ambig_clk : 'a
    ; ambig_edge : 'a
    ; active_pins : 'a [@bits 8]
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
  let rise_coinc = Array.init 8 ~f:(fun _ -> Variable.reg spec ~width:12) in
  let fall_coinc = Array.init 8 ~f:(fun _ -> Variable.reg spec ~width:12) in

  let done_ = Variable.reg spec ~width:1 in
  let valid = Variable.reg spec ~width:1 in
  let clk_pin = Variable.reg spec ~width:3 in
  let sample_edge = Variable.reg spec ~width:1 in
  let ambig_clk = Variable.reg spec ~width:1 in
  let ambig_edge = Variable.reg spec ~width:1 in
  let active_pins = Variable.reg spec ~width:8 in

  let pin_rise = sync_qq.value &: ~: (prev.value) in
  let pin_fall = ~: (sync_qq.value) &: prev.value in
  let pin_edge = pin_rise |: pin_fall in

  let sat_inc (v : Variable.t) =
    when_ (v.value <>: ones 12) [ v <-- v.value +:. 1 ]
  in

  (* Combinational argmax over edge_cnt[0..7] *)
  let max_idx, max_cnt, second_cnt =
    let best_i = ref (zero 3) in
    let best_c = ref (zero 12) in
    let sec_c = ref (zero 12) in
    for p = 0 to 7 do
      let c = edge_cnt.(p).value in
      let gt_best = c >: !best_c in
      let gt_sec = c >: !sec_c in
      sec_c := mux2 gt_best !best_c (mux2 gt_sec c !sec_c);
      best_c := mux2 gt_best c !best_c;
      best_i := mux2 gt_best (of_int ~width:3 p) !best_i
    done;
    !best_i, !best_c, !sec_c
  in

  let sel_rise_coinc =
    mux max_idx (Array.to_list (Array.map rise_coinc ~f:(fun v -> v.value)))
  in
  let sel_fall_coinc =
    mux max_idx (Array.to_list (Array.map fall_coinc ~f:(fun v -> v.value)))
  in
  let active_mask =
    concat_lsb (List.init 8 ~f:(fun p -> edge_cnt.(p).value >=:. 2))
  in

  compile
    [ sync_q <-- i.pins_in
    ; sync_qq <-- sync_q.value
    ; prev <-- sync_qq.value
    ; done_ <-- gnd
    ; if_
        i.clear
        (List.concat
           [ Array.to_list (Array.map edge_cnt ~f:(fun v -> v <-- zero 12))
           ; Array.to_list (Array.map rise_coinc ~f:(fun v -> v <-- zero 12))
           ; Array.to_list (Array.map fall_coinc ~f:(fun v -> v <-- zero 12))
           ; [ valid <-- gnd
             ; clk_pin <-- zero 3
             ; sample_edge <-- gnd
             ; ambig_clk <-- gnd
             ; ambig_edge <-- gnd
             ; active_pins <-- zero 8
             ]
           ])
        (List.concat
           [ List.init 8 ~f:(fun p ->
               let other_edges =
                 (pin_edge &: ~: (of_int ~width:8 (1 lsl p))) <>:. 0
               in
               proc
                 [ when_ (bit pin_edge p) [ sat_inc edge_cnt.(p) ]
                 ; when_ (bit pin_rise p &: other_edges) [ sat_inc rise_coinc.(p) ]
                 ; when_ (bit pin_fall p &: other_edges) [ sat_inc fall_coinc.(p) ]
                 ])
           ; [ when_
                 i.eval_start
                 [ done_ <-- vdd
                 ; active_pins <-- active_mask
                 ; if_
                     (max_cnt >=:. 4)
                     [ valid <-- vdd
                     ; clk_pin <-- max_idx
                     ; ambig_clk <-- ((sll second_cnt 1) >: max_cnt)
                     ; ambig_edge <-- (sel_rise_coinc ==: sel_fall_coinc)
                     ; sample_edge <-- (sel_fall_coinc <: sel_rise_coinc)
                     ]
                     [ valid <-- gnd
                     ; ambig_clk <-- vdd
                     ; ambig_edge <-- vdd
                     ]
                 ]
             ]
           ])
    ];
  { O.done_ = done_.value
  ; valid = valid.value
  ; clk_pin = clk_pin.value
  ; sample_edge = sample_edge.value
  ; ambig_clk = ambig_clk.value
  ; ambig_edge = ambig_edge.value
  ; active_pins = active_pins.value
  }
;;

let circuit () =
  let module C = Circuit.With_interface (I) (O) in
  C.create_exn ~name:"clock_infer" (create (Scope.create ()))
;;
