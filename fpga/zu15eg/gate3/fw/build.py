"""Link the separate Gate 3 probe against the signed Gate 2 standalone BSP."""
import hashlib
import json
import os
from pathlib import Path
import vitis


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


here = Path(__file__).resolve().parent
repo = here.parents[3]
baseline = Path(os.environ["GATE3_GATE2_FW"]).resolve(strict=True)
xsa = Path(os.environ["GATE3_XSA"]).resolve(strict=True)
out = Path(os.environ["GATE3_FW_OUT"]).resolve()
if out.exists():
    raise ValueError("Use a fresh Gate 3 Vitis workspace")
identity = json.loads((baseline / "firmware_manifest.json").read_text())
if sha(xsa) != identity["xsa_sha256"] or sha(baseline / identity["elf"]) != identity["elf_sha256"]:
    raise ValueError("Gate 2 BSP identity mismatch")
client = vitis.create_client()
client.set_workspace(path=str(out))
platform_component = client.create_platform_component(
    name="gate3_a53", hw_design=str(xsa), os="standalone", cpu="psu_cortexa53_0",
    domain_name="a53_standalone", generate_dtb=False, architecture="64-bit", compiler="gcc")
platform_component.build()
platform = out / "gate3_a53/export/gate3_a53/gate3_a53.xpfm"
if not platform.is_file():
    raise RuntimeError("Missing Gate 3 XSA-derived platform")
app = client.create_app_component(name="gate3_board_test", platform=str(platform),
                                  domain="a53_standalone", template="empty_application")
sources = [here / "board_test.c", here.parents[1] / "gate2/fw/gate2_soc.h",
           repo / "sw/thermo5_driver/thermo5_regs.h"]
for source in sources:
    app.import_files(from_loc=str(source.parent), files=[source.name], dest_dir_in_cmp="src")
app.build()
elf = out / "gate3_board_test/build/gate3_board_test.elf"
if not elf.is_file():
    raise RuntimeError("Missing Gate 3 ELF")
(out / "firmware_manifest.json").write_text(json.dumps({
    "architecture": "aarch64", "os": "standalone", "xsa_sha256": sha(xsa),
    "gate2_elf_sha256": identity["elf_sha256"], "platform_sha256": sha(platform),
    "elf_sha256": sha(elf), "elf": elf.relative_to(out).as_posix(),
    "sources_sha256": {p.relative_to(repo).as_posix(): sha(p) for p in sources},
}, indent=2) + "\n")
print("GATE3_A53_ELF_COMPLETE", flush=True)
