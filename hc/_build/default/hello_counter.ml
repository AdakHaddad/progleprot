open! Core
open Hardcaml
open Signal

module I = struct
  type 'a t =
    { clk : 'a
    ; rst_n : 'a
    ; en : 'a
    }
  [@@deriving hardcaml]
end

module O = struct
  type 'a t = { count : 'a [@bits 8] } [@@deriving hardcaml]
end

let create _scope (i : _ I.t) =
  let spec = Reg_spec.create ~clock:i.clk ~clear:(~: (i.rst_n)) () in
  let count =
    reg_fb spec ~enable:i.en ~width:8 ~f:(fun d -> d +:. 1)
  in
  { O.count }
;;

let circuit () =
  let module C = Circuit.With_interface (I) (O) in
  C.create_exn ~name:"hello_counter" (create (Scope.create ()))
;;
