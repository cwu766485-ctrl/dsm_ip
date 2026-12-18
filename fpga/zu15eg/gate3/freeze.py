"""Seal the audited deployment after offline checks; generated binaries remain local."""
import argparse
import hashlib
import json
from pathlib import Path
from shutil import copyfile
from zipfile import ZipFile, ZIP_DEFLATED
from deploy import verify, sha


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("bundle", type=Path)
    p.add_argument("checks", type=Path)
    p.add_argument("zip", type=Path)
    p.add_argument("--xsim-ef1", type=Path, required=True)
    p.add_argument("--xsim-mash11", type=Path, required=True)
    a = p.parse_args()
    bundle = a.bundle.resolve(strict=True)
    manifest = verify(bundle)
    checks = json.loads(a.checks.read_text())
    if checks["status"] != "PASS" or checks["classification"] != "OFFLINE_ONLY" or checks["hardware_tests"] != "NOT_RUN":
        raise ValueError("Missing passing offline-only checks")
    if checks.get("prepared_manifest_sha256") != sha(bundle / "manifest.json"):
        raise ValueError("Offline checks were run on a different staging manifest")
    if a.zip.exists() or manifest.get("offline_checks"):
        raise ValueError("Use an unsealed staging directory and fresh archive name")
    copyfile(a.checks, bundle / "offline_checks.json")
    for sku, log in (("ef1",a.xsim_ef1), ("mash11",a.xsim_mash11)):
        raw = log.read_bytes()
        text = raw.decode("utf-16" if raw.startswith(b"\xff\xfe") else "utf-8",errors="replace")
        if f"GATE3_OFFLINE_DRAIN_ORDER_PASS {sku}" not in text or text.count("GATE2_GOLDEN_PASS") != 4:
            raise ValueError(f"Missing {sku} electrical-independent RTL replay evidence")
        copyfile(log, bundle / f"offline_xsim_{sku}.log")
    manifest["offline_checks"] = "PASS"
    manifest["files"] = {f.relative_to(bundle).as_posix(): sha(f) for f in sorted(bundle.rglob("*"))
                         if f.is_file() and f.name != "manifest.json" and "__pycache__" not in f.parts}
    (bundle / "manifest.json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
    verify(bundle)
    with ZipFile(a.zip,"x",ZIP_DEFLATED,compresslevel=5) as archive:
        for name in (*manifest["files"],"manifest.json"):
            archive.write(bundle / name, name)
    with ZipFile(a.zip) as archive:
        if archive.testzip() is not None:
            raise ValueError("Deployment ZIP CRC failed")
        for name, expected in manifest["files"].items():
            if hashlib.sha256(archive.read(name)).hexdigest() != expected:
                raise ValueError(f"ZIP member differs from the frozen manifest: {name}")
    a.zip.with_suffix(".sha256").write_text(f"{sha(a.zip)}  {a.zip.name}\n",encoding="ascii")
    print(f"GATE3_DEPLOYMENT_FROZEN {len(manifest['files'])} hash-verified files; hardware NOT_RUN")


if __name__ == "__main__":
    main()
