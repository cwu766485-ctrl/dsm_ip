"""Check canonical V1.5 sources and frozen production RTL."""
import json
from pathlib import Path
import re
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[2]


def sources(filelist):
    for line in (ROOT / filelist).read_text().splitlines():
        line = line.strip()
        if line.startswith("-f "):
            yield from sources(line[3:])
        elif line and not line.startswith(("+", "#", "//")):
            yield line


class V15Filelists(unittest.TestCase):
    def test_both_skus_use_canonical_nonduplicated_production_sources(self):
        for sku in ("ef1", "mash11"):
            for platform in ("asic", "fpga"):
                with self.subTest(sku=sku, platform=platform):
                    entries = list(sources(f"filelists/{sku}_{platform}.f"))
                    modules = set()
                    for entry in entries:
                        path = ROOT / entry
                        self.assertTrue(path.is_file(), entry)
                        self.assertEqual(path, path.resolve(), entry)
                        for module in re.findall(r"(?m)^\s*module\s+(\w+)", path.read_text()):
                            self.assertNotIn(module, modules)
                            modules.add(module)
                    if platform == "asic":
                        self.assertIn("thermo5_asic_tx_top", modules)
                        self.assertNotIn("dsm_xpm_async_fifo", modules)
                        self.assertFalse(any("/top/fpga/" in entry for entry in entries))
                        self.assertFalse(any("/experimental/" in entry for entry in entries))

    def test_migration_checkpoint_preserved_production_rtl_bytes(self):
        mapping = json.loads((ROOT / "docs/exec-plans/active/physical-migration-map.json").read_text())
        for entry in mapping["entries"]:
            old, new = entry["from"], entry.get("to", "")
            if entry["action"] != "move" or not new.startswith("rtl/") or not new.endswith((".v", ".sv")):
                continue
            with self.subTest(source=old):
                original = subprocess.check_output(
                    ["git", "show", f"{mapping['baseline']}:{old}"], cwd=ROOT
                )
                migrated = subprocess.check_output(
                    ["git", "show", f"118b452:{new}"], cwd=ROOT
                )
                self.assertEqual(original, migrated)


if __name__ == "__main__":
    unittest.main()
