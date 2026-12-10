# 1 "/home/muqtada/Documents/progleprot/hc_test/../hc/log_bucket.ml"
open! Core
open Hardcaml
open Signal

module Make (P : sig
    val w : int
    val frac : int
  end) =
struct
  let idx_w = Int.ceil_log2 P.w + P.frac

  module I = struct
    type 'a t = { x : 'a [@bits P.w] } [@@deriving hardcaml]
  end

  module O = struct
    type 'a t = { idx : 'a [@bits idx_w] } [@@deriving hardcaml]
  end

  let create _scope (i : _ I.t) =
    let msb_w = Int.ceil_log2 P.w in
    let cases =
      List.init P.w ~f:(fun b ->
        let msb_sig = of_int ~width:msb_w b in
        let frac_bits =
          if P.frac = 0
          then empty
          else if b >= P.frac
          then select i.x (b - 1) (b - P.frac)
          else
            let shifted = sll i.x (P.frac - b) in
            select shifted (P.frac - 1) 0
        in
        let idx_val =
          if P.frac = 0 then msb_sig else msb_sig @: frac_bits
        in
        bit i.x b, idx_val)
    in
    let rec build = function
      | [] -> zero idx_w
      | (cond, value) :: rest -> mux2 cond value (build rest)
    in
    let idx = build (List.rev cases) in
    { O.idx }
  ;;

  let circuit () =
    let module C = Circuit.With_interface (I) (O) in
    C.create_exn ~name:"log_bucket_hc" (create (Scope.create ()))
  ;;
end
