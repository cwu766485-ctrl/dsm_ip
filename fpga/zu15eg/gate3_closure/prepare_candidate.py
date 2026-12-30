"""Assemble an isolated deployment bundle from qualified closure images."""
import argparse
import hashlib
import io
import json
from pathlib import Path
import shutil
import sys
import xml.etree.ElementTree as ET
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "gate3"))
from deploy import verify


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def bsp_contract(hwh):
    ps = next(row for row in hwh.findall(".//MODULE") if row.get("MODTYPE") == "zynq_ultra_ps_e")
    settings = sorted((x.get("NAME"), x.get("VALUE")) for x in ps.findall("./PARAMETERS/PARAMETER"))
    segments = sorted((x.get("INSTANCE"), x.get("BASEVALUE"), x.get("HIGHVALUE"))
                      for x in hwh.findall(".//MEMRANGE"))
    return settings, segments


def copy_image(bundle, sku, image, reference, diagnostic, manifest, bsp_xsa):
    dest = bundle / sku
    for name in ("gate2.bit", "gate2.xsa", "gate2.ltx"):
        shutil.copyfile(image / name, dest / name)
    with ZipFile(io.BytesIO((dest / "gate2.xsa").read_bytes())) as xsa:
        if xsa.testzip() is not None or xsa.read("gate2.bit") != (dest / "gate2.bit").read_bytes():
            raise ValueError(f"{sku}: routed BIT and XSA do not match")
        hwh = ET.fromstring(xsa.read("soc.hwh"))
        if not any(row.get("INSTANCE") == "dma_error" and row.get("BASEVALUE") == "0x80000000"
                   and row.get("HIGHVALUE") == "0xFFFFFFFF" for row in hwh.findall(".//MEMRANGE")):
            raise ValueError(f"{sku}: candidate XSA lacks the DMA error segment")
        init = xsa.read("psu_init.tcl")
        (dest / "psu_init.tcl").write_bytes(init)
    if bsp_xsa:
        with ZipFile(bsp_xsa) as bsp:
            if (bsp.testzip() is not None or bsp.read("psu_init.tcl") != init or
                    bsp_contract(ET.fromstring(bsp.read("soc.hwh"))) != bsp_contract(hwh)):
                raise ValueError(f"{sku}: preflight BSP and routed XSA have different platform contracts")
    bound_xsa = sha(bsp_xsa or dest / "gate2.xsa")
    for folder, name, profile, identity_name in (
        (reference, "gate2_tx.elf", "reference", "firmware_manifest.json"),
        (diagnostic, "gate3_board_test.elf", "diagnostic", "probe_manifest.json"),
    ):
        identity = json.loads((folder / "manifest.json").read_bytes())
        if (identity["profile"], identity["xsa_sha256"], identity["elf_sha256"]) != (
            profile, bound_xsa, sha(folder / "closure.elf")
        ):
            raise ValueError(f"{sku}: wrong {profile} ELF identity")
        shutil.copyfile(folder / "closure.elf", dest / name)
        shutil.copyfile(folder / "manifest.json", dest / identity_name)
    for name in ("gate2.bit", "gate2.xsa", "gate2.ltx", "psu_init.tcl", "gate2_tx.elf",
                 "gate3_board_test.elf", "firmware_manifest.json", "probe_manifest.json"):
        manifest["files"][f"{sku}/{name}"] = sha(dest / name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base", type=Path, help="Verified v1.0 kit with XSDB ARM-DAP compatibility")
    parser.add_argument("output", type=Path)
    parser.add_argument("--bsp-xsa", type=Path,
                        help="Optional preflight BSP; PS settings, address map and init must match the routed XSA")
    parser.add_argument("--image", action="append", nargs=4, metavar=("SKU", "ROUTE_DIR", "REF_BUILD", "DIAG_BUILD"),
                        required=True, help="Provide a qualified route and bound firmware pair per updated SKU")
    args = parser.parse_args()
    output = args.output.resolve()
    manifest = verify(args.base.resolve())
    shutil.copytree(args.base, output)
    updates = set()
    for sku, route, reference, diagnostic in args.image:
        if sku not in ("ef1", "mash11") or sku in updates:
            raise ValueError("Invalid or duplicate SKU")
        updates.add(sku)
        copy_image(output, sku, Path(route), Path(reference), Path(diagnostic), manifest, args.bsp_xsa)
    manifest["closure_updated_skus"] = sorted(updates)
    if args.bsp_xsa:
        manifest["closure_preflight_bsp_sha256"] = sha(args.bsp_xsa)
    manifest["base_manifest_sha256"] = sha(args.base / "manifest.json")
    (output / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    verify(output)


if __name__ == "__main__":
    main()
