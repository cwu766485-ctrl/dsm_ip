"""Run the dependency-ordered full matrix, retaining isolated failed attempts."""
from types import SimpleNamespace
import sys
from run import VARIANTS, ROOT, execute
from stages import dispatch

def main(out,source,resume=False):
    statuses=[]
    def stage(name,variant='A0',scope='four'):
        args=SimpleNamespace(phase=name,variant=variant,scope=scope,source_root=source,resume=resume,fresh=not resume)
        try:
            cmd=[sys.executable,ROOT/'tools/v21/run.py','--phase',name,'--variant',variant,'--scope',scope,'--out',out,'--resume' if resume else '--fresh']
            if source:cmd += ['--source-root',source]
            execute(cmd,ROOT,out/f'campaign_{name}_{scope}_{variant}.log')
        except Exception as error:
            statuses.append((name,variant,scope,'FAIL',str(error)));print(error,flush=True);return False
        statuses.append((name,variant,scope,'COMPLETE',''));return True
    import json
    try:
        if not (out/'phase0/preflight.json').is_file() and not stage('preflight'):
            raise RuntimeError('Phase 0 failed')
        if not stage('baseline'):
            raise RuntimeError('Phase 1 failed')
        stage('model')
        if not stage('miter'):
            raise RuntimeError('Miter hard gate failed')
        stage('mutation')
        stage('compatibility')
        for v in VARIANTS:
            if v!='A0':stage('formal',v)
            stage('feedback',v)
        compatible=[]
        for v in VARIANTS:
            if stage('uvm',v) and stage('comm',v) and stage('rf',v):compatible.append(v)
        if len(compatible)==len(VARIANTS) and stage('audit'):
            stage('coverage')
        stage('lint')
        for v in compatible:
            for scope in ('single','four','top'):
                if stage('synth',v,scope):
                    stage('sta',v,scope)
                    stage('sta_project',v,scope)
                    if scope!='single' and stage('lec',v,scope):
                        gls_pass=stage('gls',v,scope)
                        if gls_pass or (out/'gls'/scope/v/'functional_products.json').is_file():
                            stage('power',v,scope)
                            if scope=='four' and (out/'power'/scope/v/'products.json').is_file():
                                try:
                                    execute([sys.executable,ROOT/'asic/v21/power_sensitivity.py',out,v],ROOT,out/f'campaign_sensitivity_{v}.log')
                                    statuses.append(('sensitivity',v,scope,'COMPLETE',''))
                                except Exception as error:
                                    statuses.append(('sensitivity',v,scope,'FAIL',str(error)))
        for v in compatible:
            if (out/'fm/top'/v/'products.json').is_file():stage('physical',v,'top')
    finally:
        (out/'campaign_status.json').write_text(json.dumps(statuses,indent=2))
        stage('pack')
    if any(x[3]=='FAIL' for x in statuses):
        raise RuntimeError('Campaign has open or failed stages; see campaign_status.json')
