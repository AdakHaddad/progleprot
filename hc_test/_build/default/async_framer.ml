# 1 "/home/muqtada/Documents/progleprot/hc_test/../hc/async_framer.ml"
open! Core
open Hardcaml
open Signal

module I = struct
  type 'a t =
    { clk : 'a
    ; rst_n : 'a
    ; signal_in : 'a
    ; clear : 'a
    ; bit_period : 'a [@bits 16]
    ; word_bits_m1 : 'a [@bits 4] (* 7 = 8 bits, 8 = 9 bits *)
    ; parity_en : 'a
    ; parity_odd : 'a
    ; stop_bits_2 : 'a
    ; msb_first : 'a
    }
  [@@deriving hardcaml]
end

module O = struct
  type 'a t =
    { word_valid : 'a
    ; word_data : 'a [@bits 16]
    ; frame_err : 'a
    ; frames_ok : 'a [@bits 8]
    ; frames_err : 'a [@bits 8]
    }
  [@@deriving hardcaml]
end

let s_idle = 0
let s_start_half = 1
let s_data = 2
let s_parity = 3
let s_stop1 = 4
let s_stop2 = 5

let create _scope (i : _ I.t) =
  let spec =
    Reg_spec.create ~clock:i.clk ~reset:(~: (i.rst_n)) ()
    |> Reg_spec.override ~reset_edge:Edge.Falling ~reset:i.rst_n
  in
  let open Always in
  let state = Variable.reg spec ~width:3 in
  let sync_q = Variable.reg spec ~width:1 in
  let sync_qq = Variable.reg spec ~width:1 in
  let prev = Variable.reg spec ~width:1 in
  let timer = Variable.reg spec ~width:16 in
  let bit_idx = Variable.reg spec ~width:4 in
  let shift = Variable.reg spec ~width:16 in
  let parity_acc = Variable.reg spec ~width:1 in
  let word_valid = Variable.reg spec ~width:1 in
  let word_data = Variable.reg spec ~width:16 in
  let frame_err = Variable.reg spec ~width:1 in
  let frames_ok = Variable.reg spec ~width:8 in
  let frames_err = Variable.reg spec ~width:8 in

  let half_period = srl i.bit_period 1 in
  let bit_period_m1 = i.bit_period -:. 1 in
  let half_period_m1 = half_period -:. 1 in
  let fall_edge = prev.value &: ~: (sync_qq.value) in
  let parity_ok = (parity_acc.value ^: sync_qq.value) ==: i.parity_odd in

  let record_err =
    [ frame_err <-- vdd
    ; when_ (frames_err.value <>: ones 8) [ frames_err <-- frames_err.value +:. 1 ]
    ]
  in
  let record_ok =
    [ word_valid <-- vdd
    ; word_data <-- shift.value
    ; when_ (frames_ok.value <>: ones 8) [ frames_ok <-- frames_ok.value +:. 1 ]
    ]
  in

  compile
    [ sync_q <-- i.signal_in
    ; sync_qq <-- sync_q.value
    ; prev <-- sync_qq.value
    ; word_valid <-- gnd
    ; frame_err <-- gnd
    ; if_
        i.clear
        [ state <--. s_idle
        ; timer <-- zero 16
        ; bit_idx <-- zero 4
        ; shift <-- zero 16
        ; parity_acc <-- gnd
        ; frames_ok <-- zero 8
        ; frames_err <-- zero 8
        ]
        [ switch
            state.value
            [ ( of_int ~width:3 s_idle
              , [ when_
                    (fall_edge &: (i.bit_period >:. 3))
                    [ timer <-- half_period_m1; state <--. s_start_half ]
                ] )
            ; ( of_int ~width:3 s_start_half
              , [ if_
                    (timer.value ==:. 0)
                    [ if_
                        (~: (sync_qq.value))
                        [ timer <-- bit_period_m1
                        ; bit_idx <-- zero 4
                        ; shift <-- zero 16
                        ; parity_acc <-- gnd
                        ; state <--. s_data
                        ]
                        [ state <--. s_idle ]
                    ]
                    [ timer <-- timer.value -:. 1 ]
                ] )
            ; ( of_int ~width:3 s_data
              , [ if_
                    (timer.value ==:. 0)
                    [ timer <-- bit_period_m1
                    ; parity_acc <-- (parity_acc.value ^: sync_qq.value)
                    ; if_
                        i.msb_first
                        [ shift <-- (select shift.value 14 0 @: sync_qq.value) ]
                        [ shift
                          <-- (shift.value
                              |: log_shift sll (uresize sync_qq.value 16) bit_idx.value)
                        ]
                    ; if_
                        (bit_idx.value ==: i.word_bits_m1)
                        [ if_
                            i.parity_en
                            [ state <--. s_parity ]
                            [ state <--. s_stop1 ]
                        ]
                        [ bit_idx <-- bit_idx.value +:. 1 ]
                    ]
                    [ timer <-- timer.value -:. 1 ]
                ] )
            ; ( of_int ~width:3 s_parity
              , [ if_
                    (timer.value ==:. 0)
                    [ timer <-- bit_period_m1
                    ; if_
                        parity_ok
                        [ state <--. s_stop1 ]
                        (record_err @ [ state <--. s_idle ])
                    ]
                    [ timer <-- timer.value -:. 1 ]
                ] )
            ; ( of_int ~width:3 s_stop1
              , [ if_
                    (timer.value ==:. 0)
                    [ if_
                        sync_qq.value
                        [ if_
                            i.stop_bits_2
                            [ timer <-- bit_period_m1; state <--. s_stop2 ]
                            (record_ok @ [ state <--. s_idle ])
                        ]
                        (record_err @ [ state <--. s_idle ])
                    ]
                    [ timer <-- timer.value -:. 1 ]
                ] )
            ; ( of_int ~width:3 s_stop2
              , [ if_
                    (timer.value ==:. 0)
                    [ if_
                        sync_qq.value
                        (record_ok @ [ state <--. s_idle ])
                        (record_err @ [ state <--. s_idle ])
                    ]
                    [ timer <-- timer.value -:. 1 ]
                ] )
            ]
        ]
    ];
  { O.word_valid = word_valid.value
  ; word_data = word_data.value
  ; frame_err = frame_err.value
  ; frames_ok = frames_ok.value
  ; frames_err = frames_err.value
  }
;;

let circuit () =
  let module C = Circuit.With_interface (I) (O) in
  C.create_exn ~name:"async_framer" (create (Scope.create ()))
;;
