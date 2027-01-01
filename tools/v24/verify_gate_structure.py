"""Confirm all instantiated ICG cells and connections survive the scoped ECO."""
import argparse
from collections import Counter
import json
from pathlib import Path
import re

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("out", type=Path, help="Repair run directory created by repair_buffer_split.py")
root = parser.parse_args().out.resolve()
inputs = json.loads((root / "inputs.json").read_text())
old = Path(inputs["original"]) / "synthesis/top/G8"
new = root / "buffer_split/synthesis/top/G8_eco"

def module_contents(mapped):
    text = (mapped / "netlist/design.v").read_text()
    return dict(re.findall(r"^[ 	]*module\s+(\w+)\s*(\([^;]*?\);.*?^[ 	]*endmodule)", text, re.M | re.S))

def cell_instances(module):
    return re.findall(r"^\s+(\w+)\s+([\\\w\[\].]+)\s*\(([^;]*?)\);", module, re.M | re.S)

def structure(mapped):
    top = (mapped / "top.txt").read_text().strip()
    modules = {name: cell_instances(module) for name, module in module_contents(mapped).items()}
    if len(modules) != 1922:
        raise RuntimeError(f"Expected 1,922 unique mapped module definitions, found {len(modules)}")
    cells = Counter()
    gates = {}

    def walk(module, scope):
        for device, instance, connections in modules[module]:
            path = f"{scope}/{instance}" if scope else instance
            if device in modules:
                walk(device, path)
            else:
                cells[device] += 1
                if device.startswith(("CKLNQ", "CKLHQ")):
                    if path in gates:
                        raise RuntimeError(f"Duplicate clock gate instance {path}")
                    gates[path] = (device, re.sub(r"\s+", "", connections))

    walk(top, "")
    return gates, cells

before_gates, before_cells = structure(old)
after_gates, after_cells = structure(new)
added = after_cells - before_cells
removed = before_cells - after_cells
if before_gates != after_gates or len(before_gates) != 1844:
    raise RuntimeError(f"Unexpected physical clock-gate structure: {len(before_gates)} to {len(after_gates)}")
if added != {"BUFFD2BWP7T40P140": 190} or removed:
    raise RuntimeError(f"Unexpected mapped cell count delta: added {added}; removed {removed}")
before_modules, after_modules = module_contents(old), module_contents(new)
if before_modules.keys() != after_modules.keys():
    raise RuntimeError("Mapped module set changed")
changed = {name for name in before_modules if before_modules[name] != after_modules[name]}
moves = json.loads((new / "eco_manifest.json").read_text())["moves"]
if changed != {move["module"] for move in moves} or len(changed) != 16:
    raise RuntimeError("Unexpected mapped modules changed")

def port_connections(module):
    return {
        instance: (device, dict(re.findall(r"\.(\w+)\s*\(\s*([^()]*)\)", ports)))
        for device, instance, ports in cell_instances(module)
    }

for module in changed:
    expected = port_connections(before_modules[module])
    for move in (entry for entry in moves if entry["module"] == module):
        for load in move["moved_loads"]:
            instance, pin = load.rsplit("/", 1)
            ports = expected[instance][1]
            if ports[pin].strip() != move["net"]:
                raise RuntimeError(f"Unexpected original pin connection: {module}/{load}")
            ports[pin] = move["newnet"]
        expected[f'{move["newnet"]}_buf'] = (move["buffer"], {"I": move["net"], "Z": move["newnet"]})
    observed = port_connections(after_modules[module])
    normalized = lambda cells: {
        instance: (device, {pin: net.strip() for pin, net in ports.items()})
        for instance, (device, ports) in cells.items()
    }
    if normalized(expected) != normalized(observed):
        raise RuntimeError(f"Unexpected cell or pin change in repaired module: {module}")
moved_pins = sum(len(move["moved_loads"]) for move in moves)
if moved_pins != 3136:
    raise RuntimeError("Unexpected moved pin count")

def sdc_commands(mapped):
    return Counter(
        line.strip() for line in (mapped / "netlist/design.sdc").read_text().splitlines()
        if line.strip() and not line.strip().startswith("#")
    )

before_sdc, after_sdc = sdc_commands(old), sdc_commands(new)
if before_sdc != after_sdc or sum(before_sdc.values()) != 3059:
    raise RuntimeError("Mapped SDC command multiset changed")

out = {
    "module_definitions_each_map": 1922,
    "identical_module_bodies": 1906,
    "targeted_dpd_module_bodies": 16,
    "exact_combinational_pin_moves": moved_pins,
    "mapped_sdc_command_multiset_identical_count": sum(before_sdc.values()),
    "input_icg_count": len(before_gates),
    "output_icg_count": len(after_gates),
    "icg_hierarchical_instance_cell_and_connections_identical": True,
    "added_cell_counts": dict(added),
    "removed_cell_counts": dict(removed),
    "clock_gating_metadata": "PWR-947 means DC relink did not identify existing gating cells.",
    "original_synthesis_gated_registers": 58129,
    "eco_relinked_inferred_gated_registers": None,
}
(root / "structural_check.json").write_text(json.dumps(out, indent=2) + "\n")
print(out)
