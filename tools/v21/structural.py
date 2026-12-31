"""Count mapped architecture state through the actual hierarchy, with no RTL estimates substituted."""
import csv,re,sys
from collections import Counter
from pathlib import Path
from run import VARIANTS

def main(out):
    rows=[]
    for scope in ('single','four','top'):
        variants=list(VARIANTS)+[v+'_eco' for v in VARIANTS if (out/'synthesis'/scope/(v+'_eco')/'top.txt').is_file()]
        for v in variants:
            d=out/'synthesis'/scope/v;net=d/'netlist/design.v'
            if not net.is_file() or not (d/'top.txt').is_file():continue
            text=net.read_text();modules={m[1]:m[2] for m in re.finditer(r'(?m)^\s*module\s+(\w+)\s*\([^;]*?\);(.*?)\bendmodule',text,re.S)};top=(d/'top.txt').read_text().strip();memo={}
            def counts(module):
                if module in memo:return memo[module]
                c=Counter()
                for inst in re.finditer(r'(?m)^\s+(\w+)\s+(\S+)\s*\(([^;]*?)\);',modules[module],re.S):
                    cell,name=inst.group(1,2)
                    if cell in modules:c.update(counts(cell));continue
                    c['leaf_cells']+=1
                    if re.match(r'(?:a_[iq]_reg|stage_reg)',name):c['wide_prefix_registers']+=1
                    elif name.startswith('pad_word_reg'):c['narrow_compensation_registers']+=1
                    elif re.match(r'(?:v_[iq]_reg|v_reg)',name):c['quantized_state_registers']+=1
                    elif re.match(r'(?:residual_reg|v_[iq]_feedback_local_reg)',name):c['feedback_registers']+=1
                    if cell.startswith(('BUFF','INV')):c['named_buff_inv_prefix_cells']+=1
                    if cell.startswith(('DFC','DFQ','SDFF','DFD','DFR')):c['named_flop_cells']+=1
                memo[module]=c;return c
            if top not in modules:raise RuntimeError(f'top {top} absent')
            c=counts(top);area=(d/'reports/post_repair_area.rpt').read_text()
            actual={}
            for key,label in [('dc_sequential_cells','Number of sequential cells'),('dc_buf_inv_cells','Number of buf/inv'),('dc_combinational_cells','Number of combinational cells')]:
                m=re.search(r'^'+re.escape(label)+r':\s*(\d+)',area,re.M)
                if m:actual[key]=int(m[1])
            rows.append({'scope':scope,'variant':v,'top':top,**dict(c),**actual,'evidence':str(net.relative_to(out))})
    if rows:
        keys=sorted(set().union(*(r.keys() for r in rows)))
        with (out/'structural.csv').open('w') as f:w=csv.DictWriter(f,keys);w.writeheader();w.writerows(rows)
if __name__=='__main__':main(Path(sys.argv[1]).resolve())
