#!/usr/bin/env python3
"""Build the local, hash-verified Thermo5 academic release archive."""

import argparse
import json
import os
import shutil
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from release_inputs import ROOT, file_hash

MANIFEST = "docs/asic/data/thermo5-v18-release-manifest.json"
SOURCE = (
    "README.md", "LICENSE", "CHANGELOG.md", "AGENTS.md", "Makefile",
    "asic", "configs", "docs", "dv", "filelists", "integration", "matlab",
    "models", "rtl", "scripts", "syn", "tests", "tools", "verification",
)


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT)


def stage_artifact(work, record):
    path = ROOT / record["path"]
    target = work / record["package_path"]
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(path, target)
    if file_hash(target) != record["sha256"]:
        raise ValueError(f"Release artifact checksum mismatch: {record['path']}")


def build(tag, output):
    revision = git("rev-parse", f"refs/tags/{tag}^{{commit}}").decode().strip()
    manifest = json.loads(git("show", f"{revision}:{MANIFEST}"))
    if manifest["git"]["tag"] != tag or manifest["release_status"] != "ACADEMIC_PORTFOLIO_RELEASE":
        raise ValueError("Tag does not identify the academic release manifest")
    if output.exists():
        raise FileExistsError(output)
    output.parent.mkdir(parents=True, exist_ok=True)

    with tempfile.TemporaryDirectory(dir=output.parent) as staging:
        work = Path(staging)
        source_tar = work / "source.tar"
        with source_tar.open("wb") as stream:
            subprocess.run(["git", "archive", "--prefix=source/", revision, *SOURCE],
                           check=True, cwd=ROOT, stdout=stream)
        with tarfile.open(source_tar) as archive:
            archive.extractall(work, filter="data")
        source_tar.unlink()

        for artifact in manifest["package_artifacts"]:
            stage_artifact(work, artifact)
        (work / "RELEASE_REVISION").write_text(f"{tag}\n{revision}\n")
        paths = sorted(path for path in work.rglob("*") if path.is_file() and not path.is_symlink())
        (work / "SHA256SUMS").write_text(
            "".join(f"{file_hash(path)}  {path.relative_to(work)}\n" for path in paths)
        )
        archive_path = work / "release.tar.gz"
        members = sorted(work.iterdir())
        with tarfile.open(archive_path, "w:gz") as archive:
            for member in members:
                archive.add(member, arcname=member.name)
        os.link(archive_path, output)
    print(f"{file_hash(output)}  {output}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--tag", required=True)
    parser.add_argument("--output", required=True, type=lambda name: Path(name).resolve())
    args = parser.parse_args()
    try:
        build(args.tag, args.output)
    except (OSError, ValueError, KeyError, subprocess.SubprocessError, tarfile.TarError) as exc:
        parser.exit(2, f"Release packaging failed: {exc}\n")


if __name__ == "__main__":
    main()
