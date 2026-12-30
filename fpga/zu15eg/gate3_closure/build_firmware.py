"""Build an isolated board-test/reference ELF using the matching Vitis BSP."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bsp_workspace", type=Path)
    parser.add_argument("xsa", type=Path)
    parser.add_argument("profile", choices=("reference", "diagnostic", "streaming"))
    parser.add_argument("output", type=Path)
    parser.add_argument("--gcc", type=Path, default=Path(
        "D:/AMDDesignTools/2026.1/Vitis/gnu/aarch64/nt/aarch64-none/bin/aarch64-none-elf-gcc.exe"))
    args = parser.parse_args()
    here = Path(__file__).resolve().parent
    workspace = args.bsp_workspace.resolve(strict=True)
    manifest = json.loads((workspace / "firmware_manifest.json").read_text())
    if sha(args.xsa) != manifest["xsa_sha256"]:
        raise ValueError("BSP was built against a different XSA")
    if sha(workspace / manifest["elf"]) != manifest["elf_sha256"]:
        raise ValueError("Input BSP application identity mismatch")
    output = args.output.resolve()
    output.mkdir(parents=True)
    app = workspace / ("gate2_tx" if args.profile == "reference" else "gate3_board_test") / "src"
    platform_name = "gate2_a53" if args.profile == "reference" else "gate3_a53"
    bsp = workspace / platform_name / "export" / platform_name / "sw/a53_standalone"
    driver = here.parents[2] / "sw/thermo5_driver"
    sources = (
        [here / "reference.c", driver / "thermo5_drv.c", driver / "examples/tx_basic.c"]
        if args.profile == "reference" else [here / "diagnostic.c"]
    )
    spec = "-specs=" + str(bsp / "Xilinx.spec")
    common = [str(args.gcc), spec]
    objects = []
    with (output / "build.log").open("w", encoding="utf-8") as log:
        for source in sources:
            obj = output / (source.stem + ".o")
            flags = ["-DSDT", "-O0", "-g3", "-Wall", "-Wextra", "-U__clang__"]
            if args.profile == "streaming":
                flags.append("-DCLOSURE_STREAM_ONLY")
            includes = [bsp / "include", app, driver, driver / "examples"]
            subprocess.run(common + flags + ["-I" + str(p) for p in includes] +
                           ["-c", str(source), "-o", str(obj)], cwd=output, check=True,
                           stdout=log, stderr=subprocess.STDOUT)
            objects.append(str(obj))
        elf = output / "closure.elf"
        subprocess.run(common + objects + ["-Wl,-T," + str(app / "lscript.ld"),
                       "-L" + str(bsp / "lib"),
                       "-Wl,--start-group,-lxilstandalone,-lxiltimer,-lxil,-lgcc,-lc,--end-group",
                       "-o", str(elf)], cwd=output, check=True, stdout=log, stderr=subprocess.STDOUT)
    dependencies = sources + (
        [here.parent / "gate2/fw/main.c", here.parent / "gate2/fw/gate2_soc.h",
         driver / "examples/tx_basic.h", driver / "thermo5_drv.h",
         driver / "thermo5_hal.h", driver / "thermo5_regs.h"]
        if args.profile == "reference" else
        [here.parent / "gate3/fw/board_test.c", here.parent / "gate2/fw/gate2_soc.h",
         driver / "thermo5_regs.h"]
    )
    (output / "manifest.json").write_text(json.dumps({
        "profile": args.profile, "elf_sha256": sha(elf), "xsa_sha256": sha(args.xsa),
        "parent_elf_sha256": manifest["elf_sha256"],
        "source_sha256": {p.name: sha(p) for p in dependencies}
    }, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
