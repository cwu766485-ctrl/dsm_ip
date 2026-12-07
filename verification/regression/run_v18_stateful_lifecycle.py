#!/usr/bin/env python3
"""Run the dual-SKU, multi-epoch software lifecycle against bit-true vectors."""

import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import random
import re
import subprocess
import sys

from run_v18_gate3 import digest
from run_v18_product_refresh import CONFIG, COVERAGE, MODEL, ROOT, build_product

sys.path.insert(0, str(MODEL))
from dsm_refmodel.thermo5 import (generate_source_vectors, one_tap_complex_coefficients,
    run_centered_cubic_ef2_inputs, run_centered_cubic_frontend, write_vectors)


def execute(output, sku, seed, binary):
    _, order, step, mode = CONFIG[sku]
    rng = random.Random(seed)
    packet = rng.choice((128, 160))
    words_per_packet = packet * 7 // 4
    words = 2 * words_per_packet
    starts = tuple(1 + n * (words_per_packet // 2) for n in range(4))
    gains = rng.choices((12288, 14336, 16384), k=4)
    coefficients = [rng.randint(lo, hi) for lo, hi in ((12300,14500), (16500,19000),
                                                        (14600,16100), (19100,20800))]
    configs = [dict(active_taps=1, coefficients=one_tap_complex_coefficients(value,0,0,0,0,0))
               for value in coefficients]
    inputs = generate_source_vectors(words=words, seed=seed, frame_start_words=starts,
                                     frame_gains=tuple(gains))
    case = output / sku / str(seed)
    case.mkdir(parents=True)
    data = case / "vectors"
    pa = run_centered_cubic_frontend(*inputs,step=step,tidsm_order=order,dsm_mode=mode,
                                     dpd_configs_by_frame=configs)
    pre_dsm = run_centered_cubic_ef2_inputs(*inputs,dpd_configs_by_frame=configs)
    write_vectors(data,*inputs,pa,ef2_words=pre_dsm)
    log = case / "sim.log"
    command = [binary,"+UVM_TESTNAME=thermo5_sku_axil_stateful_lifecycle_test",
               f"+VEC_DIR={data}",f"+ntb_random_seed={seed}",f"+CORE_WORDS={words}",
               f"+AXIL_CLOCK_PHASE_PS={rng.randrange(10000)}",
               f"+SOURCE_CLOCK_PHASE_PS={rng.randrange(8000)}",
               f"+STATEFUL_PA_STALL={rng.randrange(22, 41)}",
               "+THERMO5_SOFTWARE_LIFECYCLE_COV",
               *(f"+STATEFUL_C1_{n}={value}" for n,value in enumerate(coefficients)),
               "-cm",COVERAGE,"-cm_dir",case/"case.vdb","-l",log]
    with (case/"console.log").open("w") as stream:
        process = subprocess.run(command,cwd=case,stdout=stream,stderr=subprocess.STDOUT,
                                 timeout=180,check=False)
    content = log.read_text(errors="replace") if log.is_file() else ""
    marker = f"THERMO5_STATEFUL_LIFECYCLE_PASS source={4*packet} PA={2*words} applied=8 reset_aborted_commits=1 epochs=2"
    diagnostics = re.findall(r"^(?:\s*Error:|\s*Fatal:|UVM_(?:ERROR|FATAL) [^: \t])[^\n]*",
                             content,re.MULTILINE)
    clean = all(re.search(rf"^UVM_{kind}\s*:\s*0\s*$",content,re.MULTILINE)
                for kind in ("ERROR","FATAL"))
    passed = (process.returncode==0 and content.count(marker)==1 and clean and
              not diagnostics and (case/"case.vdb").is_dir())
    result = dict(sku=sku,seed=seed,status="PASS" if passed else "FAIL",
                  packet_beats=packet,coefficient_q14=coefficients,frame_gains=gains,
                  command=list(map(str,command)),sim_exit=process.returncode,
                  accepted_beats=4*packet if passed else None,
                  checked_words=2*words if passed else None,
                  checked_bits=512*words if passed else None,applied=8 if passed else None,
                  reset_aborted_commits=1 if passed else None,
                  log_sha256=digest(log) if log.is_file() else None,
                  vector_sha256={path.name:digest(path) for path in sorted(data.glob("*.mem"))},
                  diagnostics=diagnostics)
    (case/"result.json").write_text(json.dumps(result,indent=2)+"\n")
    print(sku,seed,result["status"],flush=True)
    return result


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output",type=Path)
    parser.add_argument("--build-root",type=Path)
    parser.add_argument("--count",type=int,default=24)
    parser.add_argument("--seed-start",type=int,default=185000)
    parser.add_argument("--jobs",type=int,default=6)
    args=parser.parse_args()
    if args.count<1 or args.jobs<1:
        parser.error("positive seed count and worker count are required")
    output=args.output.resolve()
    output.mkdir(parents=True,exist_ok=False)
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        if args.build_root:
            builds={sku:args.build_root.resolve()/sku/"uvm/axil_1" for sku in CONFIG}
        else:
            builds=dict(zip(CONFIG,pool.map(lambda sku:build_product(output/"build",sku,1),CONFIG)))
        binaries={sku:path/"simv" for sku,path in builds.items()}
        provenance = {sku:{"simv_sha256":digest(binaries[sku]),
                           "compile_log_sha256":digest(path/"compile.log")}
                      for sku,path in builds.items()}
        jobs=[pool.submit(execute,output,sku,seed,binaries[sku])
              for seed in range(args.seed_start,args.seed_start+args.count) for sku in CONFIG]
        rows=[job.result() for job in jobs]
    sources = {name:digest(ROOT/name) for name in subprocess.check_output(
        ["git","ls-files","rtl","filelists","configs/sku"],cwd=ROOT,text=True).splitlines()
        if (ROOT/name).is_file()}
    (output/"results.json").write_text(json.dumps({
        "builds":provenance,"sources_sha256":sources,"cases":rows},indent=2)+"\n")
    return int(any(row["status"]!="PASS" for row in rows))


if __name__=="__main__":
    sys.exit(main())
