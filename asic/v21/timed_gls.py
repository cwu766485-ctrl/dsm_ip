"""Run every requested timed GLS corner/scene, preserving functional and timing outcomes."""
import json
import re
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools/v21'))
from run import ROOT, execute, digest


def main(out,scope,variant,scene_args=None):
    d=out/'synthesis'/scope/variant;g=out/'gls'/scope/variant;tb=g/'tb.sv'
    cell=next(Path('/home/ray/pdk/TSMC28/standard_cell_rvt').rglob('tcbn28hpcplusbwp7t40p140.v'))
    if scope=='top':
        name='tb_thermo5_asic_tx_top';extra=[ROOT/'integration/rf_stub/thermo5_rf_serializer_model.sv'];marker='THERMO5_ASIC_PAYLOAD_PASS'
        vectors=out/'rf/vectors';scenes=[('directed',[f'+VECTORS={vectors}/directed','+WORDS=112','+PACKETS=2']),('qam',[f'+VECTORS={vectors}/qam',f"+WORDS={int((vectors/'qam_words.log').read_text().strip())}",'+PACKETS=1'])]
        sdf_cases=[('ssg0p81vm40c','max'),('ffg0p99vm40c','min')]
    else:
        name='tb_four_gate';extra=[];marker='V21_GATE_PASS';scenes=scene_args[:1] if scene_args else [('normal',[f"+WORDS={int((out/'gate_activity'/variant/'normal.words').read_text())}",'+DUTY=100',f'+VEC={out}/gate_activity/{variant}/normal',f'+FSDB={g}/normal.unused'])];sdf_cases=[('tt0p9v25c','typ')]
    results=[]
    for corner,delay in sdf_cases:
        sdf=out/'pt'/scope/variant/corner/'delay.sdf'
        if not sdf.is_file():
            results.append(dict(corner=corner,scene='all',status='BLOCKED',reason='SDF absent'));continue
        timed=g/('timed_'+corner);timed.mkdir(exist_ok=True)
        try:
            if not (timed/'simv').is_file():
                execute(['vcs','-full64','-sverilog','+neg_tchk','-negdelay','+sdfverbose','-sdf',f'{delay}:{name}.dut:{sdf}',cell,d/'netlist/design.v',*extra,tb,'-top',name,f'-Mdir={timed}/csrc','-o',timed/'simv'],timed,timed/'compile.log')
            else:
                manifest=json.loads((timed/'compile.json').read_text())
                if manifest['exit']!=0 or f'{delay}:{name}.dut:{sdf}' not in manifest['command']:raise RuntimeError('Existing timed build is not bound to requested SDF')
        except Exception as error:
            results.append(dict(corner=corner,scene='all',status='ERROR',reason=str(error)));continue
        for scene,args in scenes:
            log=timed/f'{scene}.log'
            try:
                if not log.is_file():execute([timed/'simv',*args],timed,log)
                text=log.read_text();functional=marker in text and 'Fatal:' not in text and 'DIFF ' not in text
                if scope=='top' and scene=='directed':functional=functional and all(x in text for x in ('THERMO5_ASIC_RESET_UNDERFLOW_PASS','THERMO5_ASIC_LINK_LOSS_PASS'))
                violations=[line for line in text.splitlines() if re.search(r'timing violation|SDF Error',line,re.I)]
                status='PASS' if functional and not violations else 'TIMING_FAIL' if functional else 'FUNCTIONAL_FAIL'
                result=dict(corner=corner,scene=scene,status=status,functional_pass=functional,timing_violation_count=len(violations),sdf_sha256=digest(sdf),log_sha256=digest(log),evidence=str(log))
            except Exception as error:result=dict(corner=corner,scene=scene,status='ERROR',reason=str(error))
            (timed/f'{scene}_timing_checks.json').write_text(json.dumps(result,indent=2));results.append(result)
    (g/'timed_completion.json').write_text(json.dumps(results,indent=2))
    return all(row['status']=='PASS' for row in results)


if __name__=='__main__':
    if not main(Path(sys.argv[1]).resolve(),sys.argv[2],sys.argv[3]):raise SystemExit(1)
