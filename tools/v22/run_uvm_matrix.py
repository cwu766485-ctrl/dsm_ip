"""Compare the full native V2.2 G8 UVM stream against the saved V2.1 G8 run."""
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "v21"))
from run import digest, uvm

SUFFIXES = ("d0", "d1pre", "d1", "d2", "cycles", "outer", "config", "events")


def main(out, reference, active_power=0):
    expected = sorted(reference.glob("R??/result.json"))
    if len(expected) != 16 or any(json.loads(p.read_text())["status"] != "PASS" for p in expected):
        raise ValueError("The V2.1 G8 reference must have all 16 passing cases")
    (out / "uvm").mkdir(parents=True)
    attempt = uvm(out, "G8", [], dpd_idle_hold=True, dpd_active_power=active_power)
    for result in expected:
        case = attempt / result.parent.name
        ref = json.loads(result.read_text())
        actual = json.loads((case / "result.json").read_text())
        if ref["vectors"] != actual["vectors"]:
            raise ValueError(f"Vectors differ in {case.name}")
        for suffix in SUFFIXES:
            prior = list(result.parent.glob(f"*.{suffix}.csv"))
            current = list(case.glob(f"*.{suffix}.csv"))
            if len(prior) != 1 or len(current) != 1 or digest(prior[0]) != digest(current[0]):
                raise ValueError(f"Trace differs in {case.name}: {suffix}")
        print(case.name, "MATCH", flush=True)
    if active_power:
        print(f"V24_UVM_MATRIX_PASS mode={active_power} cases=16 traces=128", flush=True)
    else:
        print("V22_UVM_MATRIX_PASS cases=16 traces=128", flush=True)


if __name__ == "__main__":
    out, reference = (Path(a).resolve() for a in sys.argv[1:3])
    main(out, reference, int(sys.argv[3]) if len(sys.argv) > 3 else 0)
