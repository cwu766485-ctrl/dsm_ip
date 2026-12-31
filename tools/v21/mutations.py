"""Compile isolated, single-fault DV builds and require a functional rejection."""
from pathlib import Path
import json
import subprocess
import sys
from run import ROOT, execute

PREFIX=ROOT/'rtl/datapath/dsm/ef1/tid32_ef1_prefix_gt_tx.sv'
WRAPPER=ROOT/'rtl/datapath/ti_duc/tid32_thermo5_fs4_multipa_tx.sv'
MUTATIONS={
 'group8':(PREFIX,'t<((l/8)*8);','t<((l/8)*8) && l!=8;'),
 'p2_layer':(PREFIX,'level[j][a][l-STRIDE];','level[j+1][a][l-STRIDE];'),
 'feedback':(PREFIX,'stage[D-1][a][31][15:0]+residual[a];','(stage[D-1][a][31][15:0]+residual[a]) ^ 16\'h0001;'),
 'q_polarity':(PREFIX,'^(l%2==0);','^(l%2!=0);'),
 'pad_short':(PREFIX,'.in_data(pad_word[PAD])','.in_data(pad_word[PAD-1])'),
 'stall':(PREFIX,'else if(bank && tid_ready)','else if(bank)'),
 'joint_ready':(WRAPPER,'assign common_ready = &pa_ready;','assign common_ready = |pa_ready;'),
 'reset_fill':(PREFIX,"pad_word[p]<=64'h6666666666666666;","pad_word[p]<=64'h0000000000000000;")}

def main(out):
    out.mkdir(parents=True)
    baseline=(ROOT/'filelists/ef1_backend.f').read_text();rows=[]
    for name,(src,old,new) in MUTATIONS.items():
        d=out/name;d.mkdir();text=src.read_text()
        if text.count(old)!=1:raise RuntimeError(f'Mutation anchor {name}')
        mutated=d/src.name;mutated.write_text(text.replace(old,new,1));fl=d/'sources.f';fl.write_text(baseline.replace(str(src.relative_to(ROOT)),str(mutated)))
        execute(['vcs','-full64','-sverilog','+define+THERMO5_V21_ALLOW_P2','-f',fl,'verification/v21/ef1_miter.sv','-top','ef1_miter',f'-Mdir={d}/csrc','-o',d/'simv'],ROOT,d/'build.log')
        with (d/'sim.log').open('w') as log:
            rc=subprocess.run([d/'simv','+SEED=2101'],cwd=d,stdout=log,stderr=subprocess.STDOUT).returncode
        result=(d/'sim.log').read_text();status='DETECTED' if ('FIRST_DIFF' in result and 'Fatal:' in result and 'V21_MITER_PASS' not in result) else 'SURVIVED'
        rows.append(dict(mutation=name,status=status,exit=rc,first_difference=next((l for l in result.splitlines() if 'FIRST_DIFF' in l),None)))
        (out/'results.json').write_text(json.dumps(rows,indent=2));print(name,status,flush=True)
    if any(x['status']!='DETECTED' for x in rows):raise RuntimeError('mutation survived')
if __name__=='__main__':main(Path(sys.argv[1]).resolve())
