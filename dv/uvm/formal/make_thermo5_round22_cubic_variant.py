#!/usr/bin/env python3.12
"""Create a formal-only Stage 2 mutant with the invalid slot marker cleared."""
import argparse
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("original", type=Path)
    parser.add_argument("variant", type=Path)
    args = parser.parse_args()
    text = args.original.read_text()
    declaration = "module dsm_interp_x2_centered_cubic_vector"
    pop_without_push = "q_count <= 2;\n          end else begin\n            q_count <= 1;"
    if text.count(declaration) != 1 or text.count(pop_without_push) != 1:
        raise ValueError("Stage 2 source does not match the reviewed transition")
    text = text.replace(declaration, "module thermo5_round22_cubic_variant")
    text = text.replace(pop_without_push, pop_without_push + "\n            q1_start <= 1'b0;")
    args.variant.write_text(text)


if __name__ == "__main__":
    main()
