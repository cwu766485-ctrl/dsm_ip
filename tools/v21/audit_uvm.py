"""Reconcile current native traces against frozen A0 and the serial model."""
import csv,json,sys
from pathlib import Path
from run import ROOT,digest
import importlib.util
spec=importlib.util.spec_from_file_location('v21_alignment',ROOT/'research/v2/entry_v21/scripts/align.py')
module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
candidate=module.candidate;a0_align=module.a0_align

def main(out):
    def full_attempts(variant):
        return sorted((p for p in (out/'uvm').glob(variant+'.*') if len(list(p.glob('R??/result.json')))==16),key=lambda p:p.stat().st_mtime_ns,reverse=True)
    frozen=[p for p in full_attempts('A0') if (p/'R01/baseline_alignment.json').exists()]
    if not frozen:raise RuntimeError('No complete frozen A0 reference')
    base=frozen[0]
    rows=[];case_rows=[];coverage_inputs=[]
    def record_cases(path,variant,phase):
        for result_path in sorted(path.glob('R??/result.json')):
            r=json.loads(result_path.read_text());case_rows.append(dict(build=path.name,phase=phase,variant=variant,case=r['id'],status=r['status'],error=r['uvm_counts']['ERROR'],fatal=r['uvm_counts']['FATAL'],path=str(result_path)))
    record_cases(base,'A0','frozen_reference')
    for v in ('A0','G8','K4','P2'):
        paths=[p for p in full_attempts(v) if p not in frozen]
        if not paths:raise RuntimeError(f'{v}: no complete native attempt')
        selected=paths[0];record_cases(selected,v,'native')
        for mode in (0,1):
            coverage_inputs.append(dict(variant=v,axil=mode,build=str(selected/f'build{mode}/simv.vdb'),case_dbs=[str(p.parent/'case.vdb') for p in sorted(selected.glob('R??/result.json')) if int(json.loads(p.read_text())['axil'])==mode]))
        for case in sorted(selected.glob('R??')):
            b=base/case.name;result=json.loads((case/'result.json').read_text());ref=json.loads((b/'result.json').read_text())
            if result['vectors']!=ref['vectors']:raise RuntimeError(f'vector difference {case}')
            for suffix in ('*.d0.csv','*.d1pre.csv','*.d1.csv','*.d2.csv','*.cycles.csv','*.outer.csv','*.config.csv','*.events.csv'):
                if digest(next(case.glob(suffix)))!=digest(next(b.glob(suffix))):raise RuntimeError(f'common trace differs {case} {suffix}')
            record=a0_align(case) if v=='A0' else candidate(case,8 if v=='K4' else 2)
            if record['status']!='PASS' or record['accepted']!=record['payload']+record['reset_discard']+record['inflight']:raise RuntimeError(record)
            record['variant']=v;rows.append(record);(case/'alignment.json').write_text(json.dumps(record,indent=2))
            print(v,case.name,'aligned',flush=True)
    keys=sorted(set().union(*(r.keys() for r in rows)))
    with (out/'alignment.csv').open('w') as f:w=csv.DictWriter(f,keys);w.writeheader();w.writerows(rows)
    with (out/'uvm_cases.csv').open('w') as f:w=csv.DictWriter(f,case_rows[0].keys());w.writeheader();w.writerows(case_rows)
    (out/'coverage_inputs.json').write_text(json.dumps(coverage_inputs,indent=2))
if __name__=='__main__':main(Path(sys.argv[1]).resolve())
