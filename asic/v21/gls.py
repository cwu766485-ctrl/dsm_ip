"""Zero-delay mapped GLS; hold the same pin-level acceptance and data contract."""
import sys
import fcntl
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools/v21'))
from run import ROOT,execute,digest
import json,re

def main(out,scope,variant):
    d=out/'synthesis'/scope/variant;top=(d/'top.txt').read_text().strip();g=out/'gls'/scope/variant
    if g.exists():
        result=g/'products.json'
        if result.is_file():
            record=json.loads(result.read_text())
            if record['netlist_sha256']==digest(d/'netlist/design.v') and all((g/n).is_file() and digest(g/n)==h for n,h in record['artifacts'].items()):print('VERIFIED_SAME_RUN_GLS_REUSE',scope,variant);return
        raise RuntimeError(f'Existing unverified GLS attempt {g}')
    g.mkdir(parents=True)
    cell=next(Path('/home/ray/pdk/TSMC28/standard_cell_rvt').rglob('tcbn28hpcplusbwp7t40p140.v'))
    if scope=='top':
        s=(ROOT/'integration/tests/tb_thermo5_asic_tx_top.sv').read_text().replace('thermo5_asic_tx_top #(.EF1_IMPL(EF1_IMPL)) dut',f'{top} dut');name='tb_thermo5_asic_tx_top';extra=[ROOT/'integration/rf_stub/thermo5_rf_serializer_model.sv']
        vectors=out/'rf/vectors';scenes=[('directed',[f'+VECTORS={vectors}/directed','+WORDS=112','+PACKETS=2']),('qam',[f'+VECTORS={vectors}/qam',f"+WORDS={int((vectors/'qam_words.log').read_text().strip())}",'+PACKETS=1'])];marker='THERMO5_ASIC_PAYLOAD_PASS'
    else:
        execute([sys.executable,ROOT/'asic/v21/four_gate.py',out,variant],ROOT,g/'generate.log')
        a=out/'gate_activity'/variant;s=(a/'tb.sv').read_text();name='tb_four_gate';extra=[]
        # Keep stable source data until the actual gate handshake and compare only common consumption.
        s=s.replace('if(pa_valid===15) begin','if(pa_valid===15 && (&pa_ready)) begin')
        s=s.replace('bit idle;', 'bit idle; bit stall; int cycle; always @(negedge clk) begin cycle++; if(stall) pa_ready=(cycle%17<6)?4\'h0:4\'hf; end')
        s=s.replace('idle=(duty==0);','stall=$test$plusargs("STALL"); idle=(duty==0);')
        s=s.replace('$fsdbDumpon;', '').replace('$fsdbDumpoff;', '').replace('$fsdbDumpfile(fsdb);$fsdbDumpvars(0,dut);','')
        s=s.replace('repeat(5) @(negedge clk);','repeat(80) @(negedge clk);')
        scenes=[]
        for scene in ('normal','high_papr','backpressure'):
            v='normal' if scene=='backpressure' else scene;n=int((a/f'{v}.words').read_text());args=[f'+WORDS={n}','+DUTY=100',f'+VEC={a/v}',f'+FSDB={g}/{scene}.unused']
            if scene=='backpressure':args.append('+STALL')
            scenes.append((scene,args))
        marker='V21_GATE_PASS'
    tb=g/'tb.sv';tb.write_text(s)
    execute(['vcs','-full64','-sverilog','+delay_mode_zero','+notimingcheck',cell,d/'netlist/design.v',*extra,tb,'-top',name,f'-Mdir={g}/csrc','-o',g/'simv'],ROOT,g/'compile.log')
    for scene,args in scenes:
        log=g/f'{scene}.log';execute([g/'simv',*args],g,log);text=log.read_text()
        if marker not in text or 'Fatal:' in text or 'DIFF ' in text:raise RuntimeError(log)
        if scope=='top' and scene=='directed' and not all(x in text for x in ('THERMO5_ASIC_RESET_UNDERFLOW_PASS','THERMO5_ASIC_LINK_LOSS_PASS')):raise RuntimeError(log)
        print(scope,variant,scene,'GLS PASS',flush=True)
    (g/'functional_products.json').write_text(json.dumps({'netlist_sha256':digest(d/'netlist/design.v'),'artifacts':{str(p.relative_to(g)):digest(p) for p in g.glob('*.log')}},indent=2))
    from timed_gls import main as timed_main
    if not timed_main(out,scope,variant,scenes):raise RuntimeError(f'Timed GLS has failed or open checks: {g}/timed_completion.json')

    (g/'products.json').write_text(json.dumps({'netlist_sha256':digest(d/'netlist/design.v'),'artifacts':{str(p.relative_to(g)):digest(p) for p in g.rglob('*.log')}},indent=2))
if __name__=='__main__':
    out=Path(sys.argv[1]).resolve()
    scope,variant=sys.argv[2:4]
    locks=out/'.scope_locks';locks.mkdir(parents=True,exist_ok=True)
    with (locks/f'gls.{scope}.{variant}.lock').open('a') as lock:
        fcntl.flock(lock,fcntl.LOCK_EX)
        main(out,scope,variant)
