"""Build the standalone Gate 2 application with the XSA-derived BSP."""
import hashlib
import json
import os
from pathlib import Path

import vitis


def main():
    xsa = Path(os.environ["GATE2_XSA"]).resolve(strict=True)
    workspace = Path(os.environ["GATE2_VITIS_OUT"]).resolve()
    if workspace.exists():
        raise ValueError("Use a fresh Vitis output directory")
    here = Path(__file__).resolve().parent
    driver = here.parents[3] / "sw" / "thermo5_driver"
    client = vitis.create_client()
    client.set_workspace(path=str(workspace))
    platform = client.create_platform_component(
        name="gate2_a53", hw_design=str(xsa), os="standalone", cpu="psu_cortexa53_0",
        domain_name="a53_standalone", generate_dtb=False, architecture="64-bit", compiler="gcc",
    )
    platform.build()
    platform_file = workspace / "gate2_a53/export/gate2_a53/gate2_a53.xpfm"
    if not platform_file.is_file():
        raise RuntimeError("Vitis did not export the A53 platform")
    app = client.create_app_component(
        name="gate2_tx", platform=str(platform_file), domain="a53_standalone",
        template="empty_application",
    )
    source_sha256 = {}
    for source, files in (
        (here, ["main.c", "gate2_soc.h"]),
        (driver, ["thermo5_drv.c", "thermo5_drv.h", "thermo5_hal.h", "thermo5_regs.h"]),
        (driver / "examples", ["tx_basic.c", "tx_basic.h"]),
    ):
        app.import_files(from_loc=str(source), files=files, dest_dir_in_cmp="src")
        for name in files:
            source_sha256[str(source.joinpath(name).relative_to(here.parents[3])).replace("\\", "/")] = \
                hashlib.sha256(source.joinpath(name).read_bytes()).hexdigest()
    app.build()
    elf = workspace / "gate2_tx/build/gate2_tx.elf"
    if not elf.is_file():
        raise RuntimeError("Vitis did not produce gate2_tx.elf")
    (workspace / "firmware_manifest.json").write_text(json.dumps({
        "architecture": "aarch64", "os": "standalone",
        "xsa": xsa.name, "xsa_sha256": hashlib.sha256(xsa.read_bytes()).hexdigest(),
        "elf": str(elf.relative_to(workspace)).replace("\\", "/"),
        "elf_sha256": hashlib.sha256(elf.read_bytes()).hexdigest(),
        "sources_sha256": source_sha256,
    }, indent=2) + "\n", encoding="utf-8")
    print("GATE2_A53_ELF_COMPLETE", flush=True)


if __name__ == "__main__":
    main()
