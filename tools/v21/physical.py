"""Run comparable physical experiments and retain independent stage failures."""
import json
import fcntl
import math
import os
import re
import sys
from pathlib import Path
from run import ROOT, execute, digest
from physical_resume import resume, checkpointed_text
from physical_netlist_audit import audit as audit_netlist
from rail_audit import main as rail_geometry
from boundary_sdc import main as boundary_sdc

CORNERS=('ssg0p81vm40c','ssg0p81v125c','ffg0p99vm40c','ffg0p99v125c','tt0p9v25c')


def selected_mapping(out,scope,variant):
    eco=variant+'_eco'
    mapped=out/'synthesis'/scope/eco
    reports=list((out/'pt_project_sdc'/scope/eco).glob('*/constraints.rpt'))
    gls=out/'gls'/scope/eco
    if (mapped/'netlist/design.v').is_file() and len(reports)==5 and all('(VIOLATED' not in p.read_text() for p in reports) and (out/'fm'/scope/eco/'products.json').is_file() and ((gls/'products.json').is_file() or (gls/'functional_products.json').is_file()) and (out/'power'/scope/eco/'products.json').is_file():return mapped,eco
    return out/'synthesis'/scope/variant,variant


def run_mode(out,scope,variant,mode,d,pdk,mapped,baseline,implementation):
    area_report=(baseline if mode=='F' else mapped)/'reports/post_repair_area.rpt'
    area=float(re.search(r'Total cell area:\s+([\d.]+)',area_report.read_text())[1])
    side=math.ceil(math.sqrt(area/0.55))+10
    p=d/mode
    pin_ref=out/'physical'/scope/'A0'/'F'/'pin_constraints.txt'
    if mode=='F' and variant!='A0' and not pin_ref.is_file():raise RuntimeError('Fixed-floorplan reference pins unavailable')
    top=(mapped/'top.txt').read_text().strip()
    manifest=dict(scope=scope,variant=variant,implementation=implementation,mode=mode,side_um=side,netlist_sha256=digest(mapped/'netlist/design.v'),sdc_sha256=digest(mapped/'netlist/design.sdc'),script_sha256=digest(ROOT/'asic/v21/apr_v2.tcl'))
    if p.exists():
        products=p/'physical_products.json';source=p/'source_manifest.json'
        if products.is_file() and source.is_file():
            saved=json.loads(source.read_text());artifacts=json.loads(products.read_text())
            if all(saved.get(k)==v for k,v in manifest.items()) and all((p/n).is_file() and digest(p/n)==h for n,h in artifacts.items()):
                print('VERIFIED_SAME_RUN_PHYSICAL_REUSE',scope,variant,mode,flush=True)
                return json.loads((p/'stage_errors.json').read_text())
        if not (p/'resume_manifest.json').is_file():raise RuntimeError(f'Existing unverified physical attempt {p}')
    else:
        p.mkdir()
        physical_sdc=p/'boundary.sdc';boundary_sdc(mapped/'netlist/design.sdc',physical_sdc)
        manifest['physical_sdc_sha256']=digest(physical_sdc)
        baseline_resume=out/'physical/top/A0/F/resume_manifest.json'
        if scope=='top' and baseline_resume.is_file() and json.loads(baseline_resume.read_text()).get('checkpointed'):
            script=p/'checkpointed.tcl';script.write_text(checkpointed_text((ROOT/'asic/v21/apr_v2.tcl').read_text()))
            manifest.update(execution_profile='NATIVE_CHECKPOINTED_STAGES',actual_script_sha256=digest(script))
        (p/'source_manifest.json').write_text(json.dumps(manifest,indent=2))
    physical_sdc=p/'boundary.sdc'
    os.environ.update(V21_APR_PIN_REF=str(pin_ref) if mode=='F' and variant!='A0' else '',V21_APR_OUT=str(p),V21_APR_TOP=top,V21_APR_NETLIST=str(mapped/'netlist/design.v'),V21_APR_SDC=str(physical_sdc),V21_APR_SIDE=str(side))
    if (p/'resume_manifest.json').is_file():
        resume(p,manifest)
    else:
        script=p/'checkpointed.tcl' if (p/'checkpointed.tcl').is_file() else ROOT/'asic/v21/apr_v2.tcl'
        execute(['icc2_shell','-f',script],p,p/'icc2.log')
    return evaluate_routed(out,scope,variant,mode,p,pdk,mapped,top,implementation,pin_ref)


def evaluate_routed(out,scope,variant,mode,p,pdk,mapped,top,implementation,pin_ref):
    if 'V21_APR_ROUTE_COMPLETE' not in (p/'icc2.log').read_text():raise RuntimeError('APR completion marker is missing')
    errors=[]
    audit=audit_netlist(p/'postroute.v');(p/'routed_netlist_audit.json').write_text(json.dumps(audit,indent=2))
    if audit['status']!='PASS':errors.append('Routed empty clock-gate or filler signal connections remain')
    route=(p/'route_check.rpt').read_text()
    if not all(re.search(pattern,route) for pattern in (r'Total number of open nets = 0\b',r'Total number of DRCs = 0\b')):errors.append('Signal routing has open nets or DRCs')
    if 'No errors found.' not in (p/'route_pg_drc.rpt').read_text():errors.append('PG DRC remains')
    pg=(p/'route_pg_connectivity.rpt').read_text()
    if any(int(x)>0 for x in re.findall(r'Number of floating (?:wires|vias|std cells|hard macros|I/O pads|terminals|hierarchical blocks):\s*(\d+)',pg)):errors.append('PG connectivity remains open')
    if mode=='F' and variant!='A0':
        def significant(file):return sorted(line.strip() for line in file.read_text().splitlines() if line.strip() and not line.lstrip().startswith('#'))
        if significant(pin_ref)!=significant(p/'pin_constraints.txt'):errors.append('Fixed-floorplan pin locations differ')
    post=p/'postroute_pt';post.mkdir()
    for corner in CORNERS:
        try:
            spefs=list(p.glob(f'postroute_{corner}.*.spef'))
            if len(spefs)!=1:raise RuntimeError(f'No unique extracted SPEF for {corner}: {spefs}')
            q=post/corner;q.mkdir();db=next((pdk/'standard_cell_rvt').rglob(f'tcbn28hpcplusbwp7t40p140{corner}.db'))
            os.environ.update(V21_POST_OUT=str(q),V21_POST_DB=str(db),V21_POST_NETLIST=str(p/'postroute.v'),V21_POST_TOP=top,V21_POST_SDC=str(p/'postroute.sdc'),V21_POST_SPEF=str(spefs[0]))
            execute(['pt_shell','-f',ROOT/'asic/v21/postroute_pt.tcl'],q,q/'pt.log')
            if 'V21_POSTROUTE_PT_COMPLETE' not in (q/'pt.log').read_text():raise RuntimeError(q)
            if '(VIOLATED' in (q/'constraints.rpt').read_text():errors.append(f'{corner} post-route constraint violations')
        except Exception as error:errors.append(f'{corner} PT: {error}')
    (post/'scope.txt').write_text('Five PVT libraries at matching temperature, typical extracted RC only. Additional signoff RC-corner mapping remains an input audit.\n')
    if scope in ('top','four'):
        try:
            execute([sys.executable,ROOT/'tools/v21/postroute_project.py',p],p,p/'postroute_project_driver.log')
            for report in (p/'postroute_project_pt').glob('*/constraints.rpt'):
                if '(VIOLATED' in report.read_text():errors.append(f'{report.parent.name} original project post-route constraint violations')
        except Exception as error:errors.append(f'Original project post-route PT: {error}')
    try:
        fm=p/'postroute_fm';fm.mkdir();db=next((pdk/'standard_cell_rvt').rglob('tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db'))
        os.environ.update(V21_POST_FM_OUT=str(fm),V21_POST_DB=str(db),V21_POST_NETLIST=str(p/'postroute.v'),V21_POST_REF=str(mapped/'netlist/design.v'),V21_POST_TOP=top,V21_APR_SVF=str(p/'apr.svf'),V21_APR_RESUME_SVF=str(p/'apr_resume.svf') if (p/'apr_resume.svf').is_file() else '',V21_APR_REPAIR_SVF=str(p/'apr_repair.svf') if (p/'apr_repair.svf').is_file() else '')
        execute(['fm_shell','-f',ROOT/'asic/v21/postroute_fm.tcl'],fm,fm/'fm.log')
        if 'V21_POSTROUTE_FM_PASS' not in (fm/'fm.log').read_text():raise RuntimeError(fm)
    except Exception as error:errors.append(f'Gate-to-gate LEC: {error}')
    if scope in ('top','four') and (post/'tt0p9v25c/postroute.sdf').is_file():
        try:execute([sys.executable,ROOT/'asic/v21/power.py',out,scope,implementation,p],p,p/'postroute_power_driver.log')
        except Exception as error:errors.append(f'Post-route power: {error}')
    (p/'stage_errors.json').write_text(json.dumps(errors,indent=2))
    artifacts=[p/'checkpointed.tcl',p/'resume_manifest.json',p/'resume.tcl',p/'icc2_resume.log',p/'source_manifest.json',p/'boundary.sdc',p/'icc2.log',p/'postroute.v',p/'postroute.sdc',p/'route_check.rpt',p/'route_pg_drc.rpt',p/'route_pg_connectivity.rpt',p/'stage_errors.json',*p.glob('postroute_*.spef'),*post.glob('*/summary.txt')]
    (p/'physical_products.json').write_text(json.dumps({str(q.relative_to(p)):digest(q) for q in artifacts if q.is_file()},indent=2))
    return errors


def main(out,variant,scope='top',modes=('F','U')):
    pdk=Path('/home/ray/pdk/TSMC28');d=out/'physical'/scope/variant;d.mkdir(parents=True,exist_ok=True)
    needed=[pdk/'full/ndm/tcbn28hpcplusbwp7t40p140.ndm/reflib.ndm',pdk/'full/tech/N28_PRTF_Syn_v1d5a/tsmcn28_9lm4X2Y2RUTRDL.tf',pdk/'rc/cln28hpc+_1p09m+ut-alrdl_4x2y2r_typical.tluplus']
    missing=[str(p) for p in needed if not p.is_file()]
    (d/'physical_readiness.md').write_text('# Physical input check\n\n'+'\n'.join(f'- {p}: {"available" if p.is_file() else "missing"}' for p in needed)+'\n')
    if missing:raise RuntimeError(f'missing physical inputs {missing}')
    os.environ.update(V21_PDK=str(pdk),V21_PHYSICAL_OUT=str(d))
    if not (d/'probe.log').is_file():execute(['icc2_shell','-f',ROOT/'asic/v21/physical_probe.tcl'],d,d/'probe.log')
    if 'V21_PHYSICAL_LIBRARY_READY' not in (d/'probe.log').read_text():raise RuntimeError('library probe unavailable')
    mapped,implementation=selected_mapping(out,scope,variant);baseline,_=selected_mapping(out,scope,'A0')
    rail_geometry(mapped/'netlist/design.v',d/'rail_geometry.json')
    failures=[]
    for mode in modes:
        if variant=='A0' and mode=='U' and (d/'F/physical_products.json').is_file():
            # The A0 fixed and utilization starting outlines, ports, constraints
            # and tool options are identical. Reuse the measured baseline once.
            reference=d/'F';source=json.loads((reference/'source_manifest.json').read_text())
            mapped_area=float(re.search(r'Total cell area:\s+([\d.]+)',(mapped/'reports/post_repair_area.rpt').read_text())[1])
            expected=dict(scope=scope,variant=variant,implementation=implementation,mode='F',side_um=math.ceil(math.sqrt(mapped_area/0.55))+10,netlist_sha256=digest(mapped/'netlist/design.v'),sdc_sha256=digest(mapped/'netlist/design.sdc'),script_sha256=digest(ROOT/'asic/v21/apr_v2.tcl'))
            if all(source.get(k)==v for k,v in expected.items()):
                artifacts=json.loads((reference/'physical_products.json').read_text())
                if all((reference/n).is_file() and digest(reference/n)==h for n,h in artifacts.items()):
                    alias=d/'U';alias.mkdir(exist_ok=True)
                    (alias/'same_run_alias.json').write_text(json.dumps(dict(reference='F',reason='Identical A0 F/U mapped design, outline, pin placement rule, PVT, routing/PG and optimizer settings',source_manifest_sha256=digest(reference/'source_manifest.json'),physical_products_sha256=digest(reference/'physical_products.json')),indent=2))
                    print('VERIFIED_IDENTICAL_A0_F_U_BASELINE',scope,flush=True)
                    failures.extend(json.loads((reference/'stage_errors.json').read_text()))
                    continue
        try:failures.extend(run_mode(out,scope,variant,mode,d,pdk,mapped,baseline,implementation))
        except Exception as error:failures.append(f'{mode}: {error}')
    (d/'physical_stage_errors.json').write_text(json.dumps(failures,indent=2))
    if failures:raise RuntimeError(failures)


if __name__=='__main__':
    out=Path(sys.argv[1]).resolve();variant,scope=sys.argv[2:4]
    locks=out/'.scope_locks';locks.mkdir(parents=True,exist_ok=True)
    with (locks/f'physical.{scope}.{variant}.lock').open('a') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        main(out,variant,scope,(sys.argv[4],) if len(sys.argv)>4 else ('F','U'))
