#!/usr/bin/env python3
"""Mutation check for the Thermo5 driver host test.

Each mutant applies one literal edit to thermo5_drv.c in a temporary copy,
then builds and runs tests/test_thermo5_drv.c against it. A mutant is
"killed" when the test fails. Every listed mutant changes a guard or a
register access the SPEC or the driver contract depends on, so the expected
result is that all of them are killed.

Usage: python3 tests/mutate.py [--cc gcc]
"""
import argparse
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

HERE = Path(__file__).resolve().parent.parent

MUTANTS = [
    ("commit_request: no pending guard",
     "    if (dev->commit_pending)\n        return t5_reject(dev, THERMO5_E_BUSY);\n", ""),
    ("set_taps: accepts 0",
     "if (active_taps < 1 || active_taps > dev->max_taps)", "if (active_taps > dev->max_taps)"),
    ("set_coeff: accepts non-elaborated taps",
     "for (uint32_t k = dev->max_taps; k < 4; k++)", "for (uint32_t k = 4; k < 4; k++)"),
    ("set_coeff: index bound off by one",
     "(unsigned)index >= THERMO5_COEFF_COUNT", "(unsigned)index > THERMO5_COEFF_COUNT"),
    ("wait_idle: allowed while RUNNING",
     "if (dev->state != THERMO5_STATE_DRAINING && dev->state != THERMO5_STATE_IDLE)\n"
     "        return t5_reject(dev, THERMO5_E_STATE);\n    rc = t5_poll",
     "    rc = t5_poll"),
    ("start: allowed while DRAINING",
     "if (dev->state != THERMO5_STATE_IDLE)\n        return t5_reject(dev, THERMO5_E_STATE); /* restart",
     "if (dev->state == THERMO5_STATE_RUNNING)\n        return t5_reject(dev, THERMO5_E_STATE); /* restart"),
    ("stop_request: allowed in any state",
     "if (dev->state != THERMO5_STATE_RUNNING)\n        return t5_reject(dev, THERMO5_E_STATE);\n"
     "    if ((rc = t5_read(dev, THERMO5_REG_STATUS, &dev->last_status)) != THERMO5_OK)\n"
     "        return rc;\n    if (!(dev->last_status & THERMO5_STATUS_RUN_ACTIVE))",
     "if ((rc = t5_read(dev, THERMO5_REG_STATUS, &dev->last_status)) != THERMO5_OK)\n"
     "        return rc;\n    if (!(dev->last_status & THERMO5_STATUS_RUN_ACTIVE))"),
    ("commit_request: allowed while DRAINING",
     "if (dev->state != THERMO5_STATE_IDLE && dev->state != THERMO5_STATE_RUNNING)\n"
     "        return t5_reject(dev, THERMO5_E_STATE);\n    if (dev->commit_pending)",
     "if (dev->state == THERMO5_STATE_UNINIT)\n"
     "        return t5_reject(dev, THERMO5_E_STATE);\n    if (dev->commit_pending)"),
    ("commit: drops the current RUN bit",
     "t5_control(dev) | THERMO5_CONTROL_COMMIT", "THERMO5_CONTROL_COMMIT"),
    ("commit_wait: allowed while idle",
     "if (dev->state != THERMO5_STATE_RUNNING)\n        return t5_reject(dev, THERMO5_E_STATE); /* would",
     "if (0)\n        return t5_reject(dev, THERMO5_E_STATE); /* would"),
    ("commit_wait: DONE not cleared",
     "return t5_write(dev, THERMO5_REG_STATUS, THERMO5_STATUS_DONE);\n        }",
     "return THERMO5_OK;\n        }"),
    ("clear_errors: also clears DONE",
     "return t5_write(dev, THERMO5_REG_STATUS, THERMO5_STATUS_ERROR);",
     "return t5_write(dev, THERMO5_REG_STATUS, THERMO5_STATUS_ERROR | THERMO5_STATUS_DONE);"),
    ("coefficient packing: tap1 in the high word",
     "((uint32_t)(uint16_t)taps[1] << 16)", "((uint32_t)(uint16_t)taps[2] << 16)"),
    ("init: IP_ID not checked",
     "if (value != THERMO5_IP_ID_VALUE)\n        return THERMO5_E_NODEV;", ""),
    ("start: does not wait for RUN_ACTIVE",
     "rc = t5_poll(dev, THERMO5_STATUS_RUN_ACTIVE, THERMO5_STATUS_RUN_ACTIVE);",
     "rc = THERMO5_OK;"),
    ("recover: does not restore the committed bundle",
     "    if (!have_committed)\n        return THERMO5_OK;    /* nothing committed yet",
     "    if (1)\n        return THERMO5_OK;    /* nothing committed yet"),
    ("recover: fault pins not checked after the reset",
     "        if (faults)\n            return THERMO5_E_HW; /* the reset did not clear",
     "        if (0)\n            return THERMO5_E_HW; /* the reset did not clear"),
    ("recover: restores the uncommitted shadow instead",
     "    committed = dev->committed;\n", "    committed = dev->shadow;\n"),
    ("recover: loses the caller's reset-image choice",
     "    dev->opts.require_reset_image = image_check; /* keep the caller's choice */\n", ""),
    ("commit_request: committed bundle not recorded",
     "    dev->committed = dev->requested;\n    dev->have_committed = 1;\n    return THERMO5_OK;",
     "    return THERMO5_OK;"),
    ("commit_request: failed COMMIT write not marked unsure",
     "        dev->commit_unsure = 1;\n", ""),
    ("resync: state from STATUS only, CONTROL.RUN ignored",
     "    if (control & THERMO5_CONTROL_RUN) {", "    if (status & THERMO5_STATUS_RUN_ACTIVE) {"),
    ("resync: no wait for RUN_ACTIVE after a landed RUN",
     "        if (!(status & THERMO5_STATUS_RUN_ACTIVE)) {", "        if (0) {"),
    ("resync: landed commit not recorded",
     "        dev->committed = dev->requested;\n        dev->have_committed = 1;\n    }", "    }"),
    ("resync: BUSY not treated as pending",
     "    dev->commit_pending = (status & THERMO5_STATUS_BUSY) ||", "    dev->commit_pending = 0 ||"),
    ("resync: uncleared DONE not treated as pending",
     "((status & THERMO5_STATUS_DONE) && dev->state == THERMO5_STATE_RUNNING);", "0;"),
    ("resync: shadow copy not reloaded",
     "    dev->shadow = shadow;\n    dev->last_status = status;", "    dev->last_status = status;"),
    ("resync: unexplained shadow difference accepted",
     "    if (hw->taps != dev->shadow.taps && !t5_landed(dev, THERMO5_REG_TAPS, hw->taps))\n        return 0;\n    for",
     "    for (int i = 0; i < 0; i++)\n        (void)i;\n    for (int j = 0; j < 0; j++)\n        (void)j;\n    if (0)\n        return 0;\n    for"),
    ("resync: RUN cleared by a reset accepted",
     "    if (run != (dev->state == THERMO5_STATE_RUNNING) && run != dev->ctl_run)\n        return 0;", ""),
    ("resync: vanished pending commit accepted",
     "    if (dev->commit_pending && !busy && !done)\n        return 0;", ""),
    ("write: RUN of the last CONTROL write not recorded",
     "        dev->ctl_run = (value & THERMO5_CONTROL_RUN) != 0;\n", "        (void)0;\n"),
    ("verify: shadow bank not compared",
     "    same = same && t5_same_config(&shadow, &dev->shadow);", ""),
    ("verify: RUN not checked while running",
     "        same = (control & THERMO5_CONTROL_RUN) && (status & THERMO5_STATUS_RUN_ACTIVE);",
     "        same = 1;"),
    ("verify: vanished pending commit accepted",
     "        same = same && (status & (THERMO5_STATUS_BUSY | THERMO5_STATUS_DONE));", "        same = same;"),
    ("commit_request: commits after a reset while running",
     "    if (dev->state == THERMO5_STATE_RUNNING && !(dev->last_status & THERMO5_STATUS_RUN_ACTIVE))\n        return THERMO5_E_LOST;\n", ""),
    ("commit_wait: a reset commit is only seen by the timeout",
     "        if (!(dev->last_status & (THERMO5_STATUS_BUSY | THERMO5_STATUS_DONE)) ||\n            !(dev->last_status & THERMO5_STATUS_RUN_ACTIVE))\n            return THERMO5_E_LOST;\n", ""),
    ("resync: STATUS.ERROR ignored",
     "    dev->resyncs++;\n    return (status & THERMO5_STATUS_ERROR) ? THERMO5_E_HW : THERMO5_OK;",
     "    dev->resyncs++;\n    return THERMO5_OK;"),
    ("set_coeff: driver copy not updated",
     "    dev->shadow.coeff_lo[index] = lo;\n", ""),
    ("get_faults: hook result ignored",
     "return dev->hal->read_faults(dev->hal->ctx, faults) == 0 ? THERMO5_OK : THERMO5_E_BUS;",
     "(void)dev->hal->read_faults(dev->hal->ctx, faults);\n    return THERMO5_OK;"),
    ("poll: timeout never reported",
     "    return THERMO5_E_TIMEOUT;\n}\n\nvoid thermo5_default_opts",
     "    return THERMO5_OK;\n}\n\nvoid thermo5_default_opts"),
]


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--cc", default="gcc")
    args = parser.parse_args()
    source = (HERE / "thermo5_drv.c").read_text()
    survived = []
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        for name, old, new in MUTANTS:
            if source.count(old) != 1:
                print(f"ERROR  {name}: the edit does not match exactly once")
                return 2
            (tmp / "thermo5_drv.c").write_text(source.replace(old, new))
            exe = tmp / "t"
            build = subprocess.run(
                [args.cc, "-std=c99", "-O1", "-w", f"-I{HERE}", f"-I{HERE / 'tests'}",
                 f"-I{HERE / 'examples'}",
                 str(tmp / "thermo5_drv.c"), str(HERE / "thermo5_fw_random.c"),
                 str(HERE / "tests" / "thermo5_mock.c"), str(HERE / "examples" / "tx_basic.c"),
                 str(HERE / "tests" / "test_thermo5_drv.c"), "-o", str(exe)],
                capture_output=True, text=True)
            if build.returncode:
                print(f"ERROR  {name}: build failed\n{build.stderr}")
                return 2
            try:
                result = subprocess.run([str(exe)], capture_output=True, text=True, timeout=60)
                killed = result.returncode != 0
            except subprocess.TimeoutExpired:
                killed = True
            print(f"{'KILLED' if killed else 'SURVIVED'}  {name}")
            if not killed:
                survived.append(name)
    total = len(MUTANTS)
    print(f"mutation score: {total - len(survived)}/{total} killed")
    return 1 if survived else 0


if __name__ == "__main__":
    sys.exit(main())
