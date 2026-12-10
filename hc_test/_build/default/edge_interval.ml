# 1 "/home/muqtada/Documents/progleprot/hc_test/../hc/edge_interval.ml"
open! Core
open Hardcaml
open Signal

module Make (P : sig
    val cnt_w : int
  end) =
struct
  module I = struct
    type 'a t =
      { clk : 'a
      ; rst_n : 'a
      ; signal_in : 'a
      }
    [@@deriving hardcaml]
  end

  module O = struct
    type 'a t =
      { event_valid : 'a
      ; interval_cycles : 'a [@bits P.cnt_w]
      ; idle : 'a
      ; level : 'a
      }
    [@@deriving hardcaml]
  end

  let create _scope (i : _ I.t) =
    let spec =
      Reg_spec.create ~clock:i.clk ~reset:(~: (i.rst_n)) ()
      |> Reg_spec.override ~reset_edge:Edge.Falling ~reset:i.rst_n
    in
    let open Always in
    let sync_q = Variable.reg spec ~width:1 in
    let sync_qq = Variable.reg spec ~width:1 in
    let prev = Variable.reg spec ~width:1 in
    let cnt = Variable.reg spec ~width:P.cnt_w in
    let seen_edge = Variable.reg spec ~width:1 in
    let event_valid = Variable.reg spec ~width:1 in
    let interval_cycles = Variable.reg spec ~width:P.cnt_w in
    let idle = Variable.reg spec ~width:1 in
    let level = Variable.reg spec ~width:1 in
    let edge_det = sync_qq.value <>: prev.value in
    let cnt_max = ones P.cnt_w in
    let cnt_max_m1 = of_int ~width:P.cnt_w ((1 lsl P.cnt_w) - 2) in
    compile
      [ sync_q <-- i.signal_in
      ; sync_qq <-- sync_q.value
      ; prev <-- sync_qq.value
      ; event_valid <-- gnd
      ; idle <-- gnd
      ; level <-- sync_qq.value
      ; if_
          edge_det
          [ when_
              seen_edge.value
              [ interval_cycles <-- cnt.value; event_valid <-- vdd ]
          ; seen_edge <-- vdd
          ; cnt <-- of_int ~width:P.cnt_w 1
          ]
          [ when_
              (cnt.value <>: cnt_max)
              [ cnt <-- cnt.value +:. 1
              ; when_
                  (cnt.value ==: cnt_max_m1)
                  [ idle <-- vdd; seen_edge <-- gnd ]
              ]
          ]
      ];
    { O.event_valid = event_valid.value
    ; interval_cycles = interval_cycles.value
    ; idle = idle.value
    ; level = level.value
    }
  ;;

  let circuit () =
    let module C = Circuit.With_interface (I) (O) in
    C.create_exn ~name:"edge_interval_hc" (create (Scope.create ()))
  ;;
end
