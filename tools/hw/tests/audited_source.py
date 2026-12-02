"""Pinned Round 13 audited RTL for waiver/root-cause audit unit tests.

The historical waiver-candidate and root-cause rules bind exact source lines
of the Round 12/13 audited product source (compile source a03c2, unchanged
through c8fe429). Round 15 removed those parameter-dead constructs from the
product RTL, so tests of the historical rules read the audited revision from
Git instead of the live tree.
"""
from __future__ import annotations

import subprocess
import tempfile
import unittest
from pathlib import Path

AUDITED_REVISION = "c8fe4299e4d87ead3daca41800ce6c331e6c0ea6"
REPO_ROOT = Path(__file__).resolve().parents[3]


def audited_tree(test: unittest.TestCase, paths: list[str]) -> Path:
    """Materialize `paths` at AUDITED_REVISION in a temporary repo root."""
    root = Path(tempfile.mkdtemp(prefix="thermo5_audited_"))
    test.addCleanup(lambda: subprocess.run(["rm", "-rf", str(root)], check=False))
    for relative in paths:
        result = subprocess.run(["git", "show", f"{AUDITED_REVISION}:{relative}"],
                                cwd=REPO_ROOT, capture_output=True, check=False)
        if result.returncode:
            test.skipTest(f"audited revision {AUDITED_REVISION} not available for {relative}")
        target = root / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(result.stdout)
    return root
