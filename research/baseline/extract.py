"""Inventory read-only mapped Verilog and Liberty; reconcile against DC area."""
import argparse
from collections import Counter, defaultdict
import csv
import hashlib
import json
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]
TARGETS = ('tid32_cartesian_fs4_gt_tx','tid32_thermo5_fs4_multipa_tx','thermo5_mash_cartesian_stage','thermo5_mash11_core')
TOP = 'thermo5_asic_tx_top'
INSTANCE = re.compile(r'^[ \t]*([\w$]+)[ \t]+(\\[^\s]+|[\w$]+)\s*\(\s*\.(.*?)\)\s*;',re.M|re.S)
PINS = re.compile(r'(?:^|,\s*\.)(\w+)\s*\(\s*([^()]*?)\s*\)')


def sha(path):
    with path.open('rb') as f:
        return hashlib.file_digest(f,'sha256').hexdigest()


def write_csv(path,rows):
    assert rows, path
    with path.open('w',newline='') as f:
        writer=csv.DictWriter(f,list(rows[0]),lineterminator="\n"); writer.writeheader(); writer.writerows(rows)


def library(path):
    result={}
    for cell in re.finditer(r'\bcell\s*\(\s*(\w+)\s*\)\s*\{(.*?)(?=\bcell\s*\(|\Z)',path.read_text(),re.S):
        data=cell[2]; area=re.search(r'\barea\s*:\s*([\d.]+)',data)
        if not area: continue
        sequential=bool(re.search(r'\b(?:ff|latch)\s*\(|\bclock_gating_integrated_cell\s*:',data))
        inputs=set()
        for pin in re.finditer(r'\bpin\s*\(\s*(\w+)\s*\)\s*\{(.*?)(?=\bpin\s*\(|\Z)',data,re.S):
            if re.search(r'\bdirection\s*:\s*input\s*;',pin[2]): inputs.add(pin[1])
        result[cell[1]]=(float(area[1]),sequential,inputs,bool(re.search(r'\bff\s*\(',data)))
    return result


def parse_netlist(path,lib):
    modules=dict(re.findall(r'^[ \t]*module\s+(\w+)\s*\([^;]*\);(.*?)^[ \t]*endmodule',path.read_text(),re.M|re.S))
    result={}
    for name,body in modules.items():
        counts=Counter(); children=[]; regs=defaultdict(list); fanout=Counter(); clocks=Counter()
        for ref,inst,ports in INSTANCE.findall(body):
            if ref in modules:
                children.append((inst,ref)); continue
            if ref not in lib: raise ValueError(f'unknown cell {ref} in {name}')
            counts[ref]+=1
            area,seq,inputs,ff=lib[ref]
            nets={k:re.sub(r'\s+','',v) for k,v in PINS.findall(ports)}
            fanout.update(nets[k] for k in inputs & nets.keys())
            if seq:
                for pin in ('CP','CK','CLK','G'):
                    if pin in nets: clocks[nets[pin]]+=1
            if ff:
                match=re.match(r'(.+_reg_)(\d+(?:__\d+)*)_$',inst)
                if match:
                    indices=match[2].split('__')
                    group=match[1]+('__'.join(indices[:-1])+'__' if len(indices)>1 else '')
                    bit=int(indices[-1])
                else:
                    group=inst; bit=0
                regs[group].append((bit,ref))
        result[name]=(counts,children,regs,fanout,clocks)
    return result


def analyze(sku,path,lib,report):
    mods=parse_netlist(path,lib)
    def descend(module):
        counts=mods[module][0].copy()
        for _,ref in mods[module][1]: counts.update(descend(ref))
        return counts
    def area(counts): return sum(lib[ref][0]*n for ref,n in counts.items())
    total=area(descend(TOP))
    dc_total=float(re.search(r'^Total cell area:\s+([\d.]+)',report.read_text(),re.M)[1])
    assert abs(total-dc_total)<0.1,(total,dc_total)
    dc_seq=float(re.search(r'^Noncombinational area:\s+([\d.]+)',report.read_text(),re.M)[1])
    assert abs(area(Counter({ref:n for ref,n in descend(TOP).items() if lib[ref][1]}))-dc_seq)<0.1
    area_rows=[]; reg_rows=[]; fanout_rows=[]; reference_rows=[]
    def visit(module,instance):
        counts,children,regs,fanout,clocks=mods[module]
        if module==TOP or module.startswith(TARGETS):
            full=descend(module)
            sequential=Counter({ref:n for ref,n in full.items() if lib[ref][1]})
            local_ff=sum(n for ref,n in counts.items() if lib[ref][3])
            matrix=[(group,values) for group,values in regs.items() if group.startswith(('a_i_reg','a_q_reg'))]
            fb=[(group,values) for group,values in regs.items() if 'feedback_local_reg' in group]
            def reg_area(groups): return sum(lib[ref][0] for _,values in groups for _,ref in values)
            def reg_bits(groups): return sum(len(values) for _,values in groups)
            area_rows.append(dict(status='SYNTHESIZED',sku=sku,instance=instance,module=module,area_um2=round(area(full),6),pct_chip=round(100*area(full)/total,5),local_area_um2=round(area(counts),6),sequential_area_um2=round(area(sequential),6),combinational_area_um2=round(area(full)-area(sequential),6),flip_flops=sum(n for ref,n in full.items() if lib[ref][3]),local_flip_flops=local_ff,local_matrix_bits=reg_bits(matrix),local_matrix_ff_area_um2=round(reg_area(matrix),6),local_feedback_bits=reg_bits(fb),local_feedback_ff_area_um2=round(reg_area(fb),6),icg_cells=sum(n for ref,n in full.items() if ref.startswith(('CKLNQ','CKLHQ'))),mux_cells=sum(n for ref,n in full.items() if ref.startswith('MUX')),buffer_cells=sum(n for ref,n in full.items() if ref.startswith(('BUFF','CKB'))),inverter_cells=sum(n for ref,n in full.items() if ref.startswith(('INV','CKND'))),full_adder_cells=sum(n for ref,n in full.items() if ref.startswith('FA')),half_adder_cells=sum(n for ref,n in full.items() if ref.startswith('HA')),explicit_adder_cells=sum(n for ref,n in full.items() if ref.startswith(('FA','HA','ADD'))),adder_operator_count='BLOCKED_GATE_DECOMPOSED',report='/'.join(report.parts[-6:])))
            if module!=TOP:
                for group,values in sorted(regs.items()):
                    bits=sorted(x[0] for x in values)
                    family='matrix' if group.startswith(('a_i_reg','a_q_reg')) else 'feedback_replica' if 'feedback_local_reg' in group else 'other'
                    reg_rows.append(dict(status='SYNTHESIZED',sku=sku,instance=instance,module=module,register=group,family=family,physical_bits=len(bits),logical_index_count=len(set(bits)),indices=' '.join(map(str,bits)),area_um2=round(sum(lib[ref][0] for _,ref in values),6)))
                for kind,net_counts in [('leaf_input_pin_loads',fanout),('local_sequential_clock_pin_loads',clocks)]:
                    for rank,(net,loads) in enumerate(net_counts.most_common(20),1):
                        fanout_rows.append(dict(status='SYNTHESIZED',sku=sku,module=module,instance=instance,kind=kind,rank=rank,net=net,loads=loads))
                for ref,n in sorted(full.items()):
                    reference_rows.append(dict(status='SYNTHESIZED',sku=sku,instance=instance,module=module,reference=ref,count=n,area_um2=round(lib[ref][0]*n,6)))
        for child,ref in children:
            visit(ref,f'{instance}/{child}')
    visit(TOP,TOP)
    return area_rows,reg_rows,fanout_rows,reference_rows


def main():
    p=argparse.ArgumentParser(); p.add_argument('--source-root',type=Path,required=True); p.add_argument('--lib',type=Path,required=True); args=p.parse_args()
    source=args.source_root.resolve(); lib=library(args.lib); out=ROOT/'research/baseline'
    a,r,f,c=[],[],[],[]
    inputs={}
    manifest=json.loads((ROOT/'docs/asic/data/thermo5-v16p1-release-manifest.json').read_text())
    for sku in ('ef1','mash11'):
        path=source/manifest['default_inputs'][sku]['netlist']['path']
        report=source/f'runs/v16p1_cg/dc/{sku}/reports/area.rpt'
        digest=sha(path); assert digest==manifest['default_inputs'][sku]['netlist']['sha256']
        inputs[sku]={'netlist_sha256':digest,'netlist':str(path.relative_to(source)),'dc_area_report':str(report.relative_to(source)),'dc_area_report_sha256':sha(report)}
        x,y,z,w=analyze(sku,path,lib,report); a+=x; r+=y; f+=z; c+=w
    for name,rows in [('area_breakdown',a),('register_inventory',r),('fanout_inventory',f),('cell_reference_inventory',c)]: write_csv(out/f'{name}.csv',rows)
    (out/'mapped_inputs.json').write_text(json.dumps({'source_manifest':'docs/asic/data/thermo5-v16p1-release-manifest.json','library_sha256':sha(args.lib),'inputs':inputs},indent=2)+'\n')
    print(f'area rows={len(a)} register groups={len(r)} fanout rows={len(f)}')

if __name__=='__main__': main()
