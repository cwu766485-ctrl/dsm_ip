"""Run the real TI-DUC long-frame matrix and independent serial oracle."""
import csv
import sys
from pathlib import Path
from run import ROOT, VARIANTS, execute, digest
sys.path.insert(0,str(ROOT/'verification/v21'))
from check_prefix import replay

def main(out, variant):
    output=out/'comm'/variant
    output.mkdir(parents=True)
    execute(['vcs','-full64','-sverilog','+define+THERMO5_V21_ALLOW_P2','-f','filelists/ef1_fpga.f',
             ROOT/'verification/v21/tb_frontend.sv','-top','tb_frontend',
             f'-pvalue+tb_frontend.EF1_IMPL={VARIANTS[variant]}',f'-Mdir={output}/csrc','-o',output/'simv'],ROOT,output/'build.log')
    rows=[]
    for inp in sorted((out/'phase0/inputs/comm').glob('*/d0.mem')) + [out/'phase0/inputs/stress_high_papr/d0.mem']:
        d=output/inp.parent.name;d.mkdir()
        execute([output/'simv',f'+INPUT={inp}',f'+OUT={d}','+GAIN=16384'],d,d/'sim.log')
        if 'V20_FRONTEND_PASS' not in (d/'sim.log').read_text():raise RuntimeError(d)
        visible=replay(d)
        for name in ('d1_packed.csv','d4_packed.csv'):
            if variant!='A0' and digest(d/name)!=digest(out/'comm/A0'/d.name/name):raise RuntimeError(f'{variant} {d.name} {name} mismatch')
        rows.append(dict(variant=variant,case=d.name,status='PASS',input_sha=digest(inp),payload_bits=visible*256,full_bits=1176*256))
    with (output/'results.csv').open('w') as f:
        writer=csv.DictWriter(f,fieldnames=rows[0].keys());writer.writeheader();writer.writerows(rows)
    print(variant,len(rows),'real TI-DUC long frames PASS',flush=True)

if __name__=='__main__':main(Path(sys.argv[1]).resolve(),sys.argv[2])
