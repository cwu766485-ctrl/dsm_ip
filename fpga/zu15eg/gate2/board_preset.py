"""Extract Vivado property assignments from the local memory-test project."""
import argparse
import json
from pathlib import Path


def tcl_string(value):
    for char in ("\\", '"', "$", "[", "]"):
        value = value.replace(char, "\\" + char)
    return '"' + value.replace("\n", "\\n").replace("\r", "\\r") + '"'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("vendor_bd", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    components = json.loads(args.vendor_bd.read_text(encoding="utf-8"))["design"]["components"]
    lines = []
    for variable, ip in (("ps_preset", "zynq_ultra_ps_e"), ("ddr4_preset", "ddr4")):
        matches = [value for value in components.values() if f":{ip}:" in value["vlnv"]]
        if len(matches) != 1:
            parser.error(f"Expected one {ip} in the board memory test")
        parameters = matches[0]["parameters"]
        words = [f"CONFIG.{name} {tcl_string(str(info['value']))}"
                 for name, info in parameters.items()]
        lines.append(f"set {variable} [list " + " ".join(words) + "]")
    args.output.write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
