#!/usr/bin/env python3
"""Native EF1 integration runs. Each invocation creates a distinct attempt."""
import argparse
import csv
import datetime
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time
import fcntl
from contextlib import nullcontext

ROOT = Path(__file__).resolve().parents[2]
TOP = 'dsm_v13_multi_sku_uvm_tb'
VARIANTS = {name: cfg['EF1_IMPL'] for name, cfg in json.loads((ROOT/'tools/v21/config/variants.json').read_text()).items()}
PRIORITY = ['R01', 'R02', 'R04', 'R11', 'R13', 'R15']
COVERAGE = 'line+cond+fsm+tgl+branch+assert'


def digest(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f, 'sha256').hexdigest()


def converter_process(command,cwd,stream,log):
    """Detect the observed Verdi startup futex stall without timing out advancing conversion."""
    args=[str(x) for x in command]
    output=Path(cwd)/Path(args[args.index('-o')+1])
    workspace=Path(cwd)/Path(args[args.index('-logdir')+1])
    process=subprocess.Popen(args,cwd=cwd,stdout=stream,stderr=subprocess.STDOUT)
    def snapshot():
        cpu=0
        pids=[process.pid]
        try:pids.extend(int(x) for x in Path(f'/proc/{process.pid}/task/{process.pid}/children').read_text().split())
        except OSError:pass
        for pid in pids:
            try:
                fields=Path(f'/proc/{pid}/stat').read_text().rsplit(')',1)[1].split()
                cpu+=int(fields[11])+int(fields[12])
            except (OSError,ValueError,IndexError):pass
        sizes=[]
        for path in [log,output,*workspace.glob('*.log')]:
            try:sizes.append((str(path),path.stat().st_size))
            except OSError:pass
        return cpu,sorted(sizes)
    previous=snapshot();last_progress=time.monotonic()
    while True:
        try:return process.wait(timeout=20),None
        except subprocess.TimeoutExpired:pass
        current=snapshot()
        if current!=previous:previous=current;last_progress=time.monotonic()
        if time.monotonic()-last_progress>=120:
            process.terminate()
            try:code=process.wait(timeout=10)
            except subprocess.TimeoutExpired:process.kill();code=process.wait()
            return code,'Converter made no CPU, log or output progress for 120 seconds'


def execute(command, cwd, log):
    start = datetime.datetime.now(datetime.timezone.utc).isoformat()
    # Coordinate independently dispatched EDA stages within a single run.
    commercial = {'vcs','dc_shell','pt_shell','fm_shell','icc2_shell','vc_static_shell','sg_shell','fsdb2saif','urg'}
    lock_root = next((p for p in log.resolve().parents if (p/'.v21_run_lock').exists()), None)
    lock = (lock_root/'.v21_run_lock').open('a') if lock_root and Path(str(command[0])).name in commercial and os.environ.get('V21_EDA_PARALLEL')!='1' else nullcontext()
    with lock as guard:
        if guard is not None:fcntl.flock(guard,fcntl.LOCK_EX)
        with log.open('w') as f:
            failure_reason=None
            if Path(str(command[0])).name=='fsdb2saif':
                rc,failure_reason=converter_process(command,cwd,f,log)
            else:
                rc = subprocess.run([str(x) for x in command], cwd=cwd, stdout=f,stderr=subprocess.STDOUT).returncode
    info = dict(command=[str(x) for x in command], cwd=str(cwd), start=start,
                end=datetime.datetime.now(datetime.timezone.utc).isoformat(),
                exit=rc, log_sha256=digest(log), environment={k:os.environ[k] for k in ("VCS_HOME","VC_STATIC_HOME","SYNOPSYS","PYTHONDONTWRITEBYTECODE") if k in os.environ})
    if failure_reason:info['failure_reason']=failure_reason
    log.with_suffix('.json').write_text(json.dumps(info, indent=2))
    if rc:
        raise RuntimeError(f'{log}: exit {rc}')


def uvm(out, variant, cases, frozen=False, default_impl=False, dpd_idle_hold=False,
        dpd_active_power=0):
    if dpd_idle_hold and (frozen or default_impl or variant != 'G8'):
        raise ValueError('The DPD idle-hold experiment requires native explicit G8')
    if dpd_active_power and (not dpd_idle_hold or not 1 <= dpd_active_power <= 7):
        raise ValueError('The DPD active-power experiment requires native G8 with idle hold')
    root = out/'phase0/a0_frozen' if frozen else ROOT
    sys.path.insert(0, str(root/'verification/regression'))
    from thermo5_regression_lib import vectors
    probe = ROOT/'verification/v21/a0_probe.sv'
    if not frozen and variant != 'A0':
        probe = ROOT/'verification/v21/prefix_probe.sv'
    attempt = Path(tempfile.mkdtemp(prefix=f'{variant}.', dir=out/'uvm'))
    rows = list(csv.DictReader((ROOT/'tools/v21/config/cases.csv').open()))
    rows.sort(key=lambda r: PRIORITY.index(r['id']) if r['id'] in PRIORITY else 6+int(r['id'][1:]))
    builds = {}
    (attempt/'attempt.json').write_text(json.dumps({'variant':variant,'frozen':frozen,'default_impl':default_impl,'cases':cases,'dpd_idle_hold':dpd_idle_hold,'dpd_active_power':dpd_active_power},indent=2))
    for row in rows:
        if cases and row['id'] not in cases:
            continue
        mode = row['axil']
        if mode not in builds:
            build = attempt/f'build{mode}'
            build.mkdir()
            args = f'-pvalue+{TOP}.DSM_ARCH=1'
            if not frozen and not default_impl:
                args += f' -pvalue+{TOP}.EF1_IMPL={VARIANTS[variant]}'
            if dpd_idle_hold:
                args += f' -pvalue+{TOP}.DPD_IDLE_HOLD=1'
            if dpd_active_power:
                args += f' -pvalue+{TOP}.DPD_ACTIVE_POWER={dpd_active_power}'
            execute(['make', '-C', root/'verification/uvm/sim', 'thermo5-vcs',
                     'THERMO5_CHECK_VECTORS=0', 'THERMO5_FIFO_IMPL=generic',
                     'THERMO5_CENTERED_CUBIC=1', 'THERMO5_LOW_POWER=0',
                     f'THERMO5_OUT={build}', f'THERMO5_USE_AXIL={mode}',
                     'THERMO5_TIDSM_ORDER=1', 'THERMO5_STEP=7168', 'THERMO5_DPD_MAX_TAPS=1',
                     f'THERMO5_TOP={TOP}', f'THERMO5_TOP_ARGS={args}',
                     f'THERMO5_COV_HIER={root}/verification/uvm/sim/dsm_v13_product_dut_coverage.hier',
                     f'THERMO5_EXTRA_SRCS={probe}' + (' +define+THERMO5_V21_ALLOW_P2' if variant == 'P2' else '')], root, build/'build.log')
            builds[mode] = build
        case = attempt/row['id']
        case.mkdir()
        data, words, packet = vectors(case, row['profile'], int(row['seed']), 1, 7168, 'tidsm')
        command = [builds[mode]/'simv', f"+UVM_TESTNAME={row['uvm_test']}",
                   f'+VEC_DIR={data}', f"+ntb_random_seed={row['seed']}", f'+CORE_WORDS={words}']
        if row['profile'] in ('restart', 'drain', 'long', 'wide'):
            command.append(f'+PACKET_BEATS={packet}')
        command += json.loads(row['extras_json']) + ['-cm', COVERAGE, '-cm_dir', str(case/'case.vdb'), '-l', str(case/'sim.log'), '+V20_CAPTURE']
        execute(command, case, case/'console.log')
        log = (case/'sim.log').read_text(errors='replace')
        counts = {kind: re.search(rf'^UVM_{kind}\s*:\s*(\d+)\s*$', log, re.M) for kind in ('ERROR', 'FATAL')}
        markers = sorted(set(re.findall(r'(?:THERMO5|DSM_V13)_[A-Z0-9_]+(?:PASS|OBSERVED)', log)))
        traces = list(case.glob('*.d1.csv'))
        if not (all(m and int(m[1]) == 0 for m in counts.values()) and any(m.endswith('_PASS') for m in markers)
                and len(traces) == 1 and traces[0].stat().st_size > 300):
            raise RuntimeError(f'UVM check failed: {case}')
        record = dict(row, status='PASS', markers=markers, uvm_counts={k:int(v[1]) for k,v in counts.items()},
                      vectors={p.name:digest(p) for p in sorted(data.glob('*.mem'))},
                      trace_hashes={p.name:digest(p) for p in case.glob('*.csv')})
        if frozen:
            from audit_uvm import a0_align
            alignment=a0_align(case)
            if alignment['status']!='PASS':raise RuntimeError(alignment)
            (case/'baseline_alignment.json').write_text(json.dumps(alignment,indent=2))
        (case/'result.json').write_text(json.dumps(record, indent=2))
        print(variant, row['id'], 'PASS', flush=True)
    return attempt


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--phase', required=True, choices=['preflight','baseline','smoke','uvm','model','miter','mutation','formal','feedback','audit','coverage','lint','compatibility','comm','rf','synth','sta','sta_project','lec','gls','power','physical','report','pack','all'])
    parser.add_argument('--variant', choices=VARIANTS, default='A0')
    parser.add_argument('--case', action='append')
    parser.add_argument('--scope', choices=['single','four','top'], default='four')
    parser.add_argument('--out', required=True, type=Path)
    parser.add_argument('--source-root', type=Path)
    parser.add_argument('--resume', action='store_true')
    parser.add_argument('--fresh', action='store_true')
    args = parser.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    from cache import key, check, save, archive_prior
    cache_key = key(args, out) if args.phase not in ('all','report','pack') else None
    if args.resume and cache_key and check(out,args,cache_key):
        print('VERIFIED_SAME_RUN_REUSE', args.phase, args.variant, args.scope)
        return
    if (args.fresh or args.resume) and args.phase not in ('all','report','pack'):
        archive_prior(out,args)
    if args.phase not in ('baseline','smoke','uvm','model'):
        from stages import dispatch
        dispatch(args, out)
    elif args.phase == 'model':
        execute([sys.executable, ROOT/'verification/v21/check_prefix.py'], ROOT, out/'model.log')
    else:
        (out/'uvm').mkdir(exist_ok=True)
        attempt=uvm(out, args.variant, args.case, frozen=args.phase == 'baseline')
        save(out,args,cache_key,list(attempt.glob('R??/result.json'))+list(attempt.glob('R??/*.csv')))
        return
    if cache_key:save(out,args,key(args,out))



if __name__ == '__main__':
    main()
