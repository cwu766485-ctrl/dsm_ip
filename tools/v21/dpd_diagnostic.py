"""Measure DPD RTL activity in the exact G8 business windows, without RTL edits."""
import json,sys,re
from pathlib import Path
from run import ROOT,execute

def main(out):
    p=out/'dpd_diagnostic';p.mkdir();s=(ROOT/'asic/power/tb_thermo5_asic_power.sv').read_text().replace('thermo5_asic_tx_top dut','thermo5_asic_tx_top #(.EF1_IMPL(1)) dut').replace('always #2285.714 core_clk = ~core_clk;', 'initial forever begin for(int k=0;k<7;k++) begin #(k<5?2285.714:2285.715) core_clk=~core_clk; end end').replace('checked == 16','checked == 64').replace('repeat (words - 16)','repeat (words - 64)').replace('repeat (9 * (words - 16))','repeat (9 * (words - 64))');tb=p/'tb.sv';tb.write_text(s)
    execute(['vcs','-full64','-sverilog','-kdb','-debug_access+all','-f','filelists/ef1_asic.f','integration/rf_stub/thermo5_rf_serializer_model.sv','verification/v21/dpd_activity_probe.sv',tb,'-top','tb_thermo5_asic_power',f'-Mdir={p}/csrc','-o',p/'simv'],ROOT,p/'build.log')
    qam=out/'rf/vectors/qam';n=int((out/'rf/vectors/qam_words.log').read_text().strip());rows=[]
    for scene in ('active_256qam','duty_50','duty_10','idle_muted'):
        log=p/f'{scene}.log';execute([p/'simv',f'+ACTIVITY_MODE={scene}',f'+VECTORS={qam}',f'+WORDS={n}','+PACKETS=1'],p,log);text=log.read_text();samples=re.findall(r'V21_DPD_DIAG .*? cycles=(\d+) ce=(\d+) empty=(\d+) empty_ce=(\d+) s6_toggle_bits=(\d+) s7_toggle_bits=(\d+)',text)
        if len(samples)!=16 or 'Fatal:' in text:raise RuntimeError(log)
        vals=list(zip(*[list(map(int,x)) for x in samples]));rows.append({'scene':scene,'lanes':len(samples),**dict(zip(('cycles','ce','empty','empty_ce','s6_toggle_bits','s7_toggle_bits'),map(sum,vals)))})
    (p/'results.json').write_text(json.dumps(rows,indent=2))
if __name__=='__main__':main(Path(sys.argv[1]).resolve())
