"""Run the original ASIC RF integration bench through native SKU selection."""
import os
import sys
from pathlib import Path
from run import ROOT, VARIANTS, execute, digest

def main(out,variant):
    d=out/'rf'/variant;d.mkdir(parents=True)
    vectors=out/'rf/vectors';vectors.mkdir(exist_ok=True)
    if variant=='A0':
        execute([sys.executable,'verification/uvm/refmodel/python/generate_thermo5_frontend_vectors.py','--output-dir',vectors/'directed','--words','112','--seed','130212','--interp-mode','centered_cubic','--dpd-profile','identity','--tidsm-order','1','--step','7168','--dsm-mode','tidsm','--frame-start-words','1,57','--frame-gains','16384,16384'],ROOT,vectors/'directed.log')
        execute([sys.executable,'integration/tests/make_qam_smoke_vectors.py','ef1',vectors/'qam'],ROOT,vectors/'qam_words.log')
    hold = os.environ.get('V22_DPD_IDLE_HOLD')
    if hold is not None and hold not in ('0', '1'):
        raise ValueError('V22_DPD_IDLE_HOLD must be 0 or 1')
    hold_arg = [] if hold is None else [f'-pvalue+tb_thermo5_asic_tx_top.DPD_IDLE_HOLD={hold}']
    execute(['vcs','-full64','-sverilog','+define+THERMO5_V21_ALLOW_P2','-f','filelists/ef1_asic.f','integration/rf_stub/thermo5_rf_serializer_model.sv','integration/tests/tb_thermo5_asic_tx_top.sv','verification/v21/rf_probe.sv','-top','tb_thermo5_asic_tx_top',f'-pvalue+tb_thermo5_asic_tx_top.EF1_IMPL={VARIANTS[variant]}',*hold_arg,f'-Mdir={d}/csrc','-o',d/'simv'],ROOT,d/'build.log')
    for scene,words,packets in [('directed',112,2),('qam',int((vectors/'qam_words.log').read_text().strip()),1)]:
        trace=d/f'{scene}_trace.csv';log=d/f'{scene}.log'
        execute([d/'simv',f'+VECTORS={vectors/scene}',f'+WORDS={words}',f'+PACKETS={packets}',f'+V21_RF_TRACE={trace}'],d,log)
        text=log.read_text();markers=['THERMO5_ASIC_PAYLOAD_PASS']
        if scene=='directed':markers+=['THERMO5_ASIC_RESET_UNDERFLOW_PASS','THERMO5_ASIC_LINK_LOSS_PASS']
        if not all(m in text for m in markers):raise RuntimeError(log)
        if variant!='A0' and digest(trace)!=digest(out/'rf/A0'/trace.name):raise RuntimeError(f'{variant} {scene} trace mismatch')
        print(variant,scene,'RF PASS',flush=True)

if __name__=='__main__':main(Path(sys.argv[1]).resolve(),sys.argv[2])
