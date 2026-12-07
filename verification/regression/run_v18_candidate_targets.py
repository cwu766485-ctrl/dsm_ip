#!/usr/bin/env python3
"""Replay scoped code-coverage targets and a separate negative control."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import subprocess
import sys

from run_v18_gate3 import digest
from run_v18_product_refresh import CONFIG, COVERAGE, MODEL, ROOT, run, vectors

CASES = (
    (0, "fifo_reset_phase", 185100, ("+FIFO_RESET_PREFETCH_ONLY", "+FIFO_RESET_DELAY=2")),
    (0, "fifo_reset_phase", 185101, ("+FIFO_RESET_DELAY=5", "+FIFO_RESET_CORE_FIRST")),
    (1, "frame_replacement", 185102, ("+PACKET_BEATS=32",)),
    (1, "frame_replacement", 185103, ("+PACKET_BEATS=32",
        "+THERMO5_FRAME_REPLACEMENT_STALL_AFTER=24", "+THERMO5_FRAME_REPLACEMENT_STALL_CYCLES=25")),
    (1, "dpd_saturation_bittrue", 185104, ("+PACKET_BEATS=32",)),
    (1, "illegal_frame", 185105, ()),
)


def case_run(sku, options, output, build):
    axil, name, seed, extra=options
    _, order, step, model=CONFIG[sku]
    case=output/sku/str(seed)
    case.mkdir(parents=True)
    if name=="dpd_saturation_bittrue":
        data=case/"vectors"
        words=56
        if run([sys.executable,MODEL/"generate_thermo5_frontend_vectors.py","--output-dir",data,
                "--words","56","--seed",str(seed),"--profile","range_stress",
                "--step",str(step),"--tidsm-order",str(order),"--dsm-mode",model,
                "--frame-start-words","1","--frame-gains","16384",
                "--dpd-profile","custom_1tap","--dpd-c1-re-q14","32767"],case/"vectors.log"):
            raise RuntimeError("DPD clamp vector generation failed")
    else:
        data,words,_=vectors(case,"restart" if name in {"frame_replacement", "stop_restart"} else "multi",
                              seed,order,step,model)
    log=case/"sim.log"
    vdb=case/"case.vdb"
    test=f"thermo5_sku_{'axil_' if axil else ''}{name}_test"
    executable=build[axil]/sku/"uvm"/f"axil_{axil}"/"simv"
    command=[executable,f"+UVM_TESTNAME={test}",f"+VEC_DIR={data}",
             f"+ntb_random_seed={seed}",f"+CORE_WORDS={words}",*extra,
             "-cm",COVERAGE,"-cm_dir",vdb,"-l",log]
    with (case/"console.log").open("w") as stream:
        process=subprocess.run(command,cwd=case,stdout=stream,stderr=subprocess.STDOUT,
                               timeout=120,check=False)
    content=log.read_text(errors="replace") if log.is_file() else ""
    markers=re.findall(r"\[SKU_PASS\]\s*(THERMO5_[^\n]+)",content)
    assertions=re.findall(r'^\s*Error: "[^\n]+',content,re.MULTILINE)
    expected_negative=name=="illegal_frame"
    clean=all(re.search(rf"^UVM_{kind}\s*:\s*0\s*$",content,re.MULTILINE)
              for kind in ("ERROR","FATAL"))
    if expected_negative:
        assertion_ok=(len(assertions)==1 and "THERMO5_AXIL_ILLEGAL_FRAME_UVM_PASS" in content
                      and subprocess.run([sys.executable,ROOT/"tools/hw/check_thermo5_axil_illegal_frame.py",log],
                                         capture_output=True,check=False).returncode==0)
    else:
        assertion_ok=not assertions
    passed=(process.returncode==0 and len(markers)==1 and clean and assertion_ok and vdb.is_dir())
    print(sku,seed,name,"PASS" if passed else "FAIL",flush=True)
    return dict(sku=sku,mode="axi_lite" if axil else "parallel",test=test,seed=seed,
                expected_negative=expected_negative,status="PASS" if passed else "FAIL",
                log=str(log.relative_to(ROOT)),log_sha256=digest(log) if log.is_file() else None,
                build_sha256=digest(executable),markers=markers,assertion_events=assertions,
                argv=list(map(str,command)))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output",type=Path)
    parser.add_argument("--parallel-root",required=True,type=Path)
    parser.add_argument("--axil-root",required=True,type=Path)
    parser.add_argument("--restart-epoch", action="store_true",
                        help="check idle STATUS and empty inventory through accepted RUN")
    args=parser.parse_args()
    output=args.output.resolve()
    output.mkdir(parents=True,exist_ok=False)
    build=[args.parallel_root.resolve(),args.axil_root.resolve()]
    cases_to_run = CASES
    if args.restart_epoch:
        cases_to_run = [
            (1, "stop_restart", 199500 + index, (
                "+PACKET_BEATS=32", "+THERMO5_RESTART_NONEMPTY_WITNESS",
                f"+THERMO5_RESTART_IDLE_HOLD_CYCLES={hold}",
                f"+AXIL_CLOCK_PHASE_PS={250 * index}",
                *(("+THERMO5_RESTART_AFTER_IDENTITY_COMMIT",) if index % 2 else ()),
            ))
            for index, hold in enumerate((4, 16, 64, 256))
        ]
    with ThreadPoolExecutor(max_workers=8) as pool:
        futures=[pool.submit(case_run,sku,options,output,build)
                 for sku in CONFIG for options in cases_to_run]
        cases=[future.result() for future in futures]
    (output/"results.json").write_text(json.dumps(cases,indent=2)+"\n")
    return int(any(row["status"]!="PASS" for row in cases))


if __name__=="__main__":
    sys.exit(main())
