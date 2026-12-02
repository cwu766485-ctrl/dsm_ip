#!/usr/bin/env python3.12
"""Generate normalized and arbitrary-perturbation Stage 2 variants for C3 miter."""
import argparse
from pathlib import Path


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("original", type=Path)
    ap.add_argument("norm_out", type=Path)
    ap.add_argument("pert_out", type=Path)
    args = ap.parse_args()

    text = args.original.read_text()
    decl = "module dsm_interp_x2_centered_cubic_vector"
    pop1 = "q_count <= 2;\n          end else begin\n            q_count <= 1;"
    pop0 = "q_count <= 1;\n        end else begin\n          q_count <= 0;"
    in_tail_port = "  input  wire logic                         in_tail,"
    for needle in (decl, pop1, pop0, in_tail_port):
        if text.count(needle) != 1:
            raise ValueError(f"Expected 1 occurrence of {needle!r}, got {text.count(needle)}")

    norm_t = text.replace(decl, "module thermo5_r23_cubic_norm")
    norm_t = norm_t.replace(pop1, pop1 + "\n            q1_start <= 1'b0;")
    norm_t = norm_t.replace(pop0, pop0 + "\n          q1_start <= 1'b0;")
    args.norm_out.write_text(norm_t)

    pert_t = text.replace(decl, "module thermo5_r23_cubic_pert")
    pert_t = pert_t.replace(
        in_tail_port,
        in_tail_port + "\n  input  wire logic                         perturb_invalid_q1_start,",
    )
    pert_t = pert_t.replace(pop1, pop1 + "\n            q1_start <= perturb_invalid_q1_start;")
    pert_t = pert_t.replace(pop0, pop0 + "\n          q1_start <= perturb_invalid_q1_start;")
    args.pert_out.write_text(pert_t)


if __name__ == "__main__":
    main()
