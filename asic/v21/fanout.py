"""Repair measured project-SDC fanout violations using matched-library buffers.

The original mapped point is immutable. Only resolved, uniquely instantiated,
exact-count driver nets are eligible for a gate-only ECO.
"""
from collections import defaultdict
from pathlib import Path
import json
import os
import re
import shutil
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[2]/'tools/v21'))
from run import ROOT, digest, execute


def measured_violations(run, scope, variant):
    violations={}
    for report in sorted((run/'pt_project_sdc'/scope/variant).glob('*/constraints.rpt')):
        section=False
        for line in report.read_text().splitlines():
            if line.strip()=='max_fanout':
                section=True
                continue
            if section and re.match(r'^\s*(?:max_\w+|min_\w+|recovery|removal)\s*$',line):section=False
            if not section:continue
            match=re.match(r'^\s*(\S+)\s+([\d.]+)\s+([\d.]+)\s+(-[\d.]+)\s+\(VIOLATED\)',line)
            if match:
                driver,limit,actual=match[1],float(match[2]),float(match[3])
                entry=violations.setdefault(driver,dict(limit=limit,actual=actual,reports=[]))
                if (limit,actual)!=(entry['limit'],entry['actual']):raise RuntimeError(f'Conflicting fanout reports {driver}')
                entry['reports'].append(str(report.relative_to(run)))
    return violations


def repair(run,scope,variant):
    violations=measured_violations(run,scope,variant)
    if not violations:
        print('No project SDC fanout violations',scope,variant)
        return None
    source=run/'synthesis'/scope/variant
    output=run/'synthesis'/scope/(variant+'_eco')
    output.mkdir();(output/'netlist').mkdir();(output/'reports').mkdir()
    netlist=source/'netlist/design.v';text=netlist.read_text();top=(source/'top.txt').read_text().strip()
    modules={m[1]:(m.start(),m.end(),m[0]) for m in re.finditer(r'(?m)^[ \t]*module\s+(\w+)\s*\([^;]*?\);.*?^[ \t]*endmodule',text,re.S|re.M)}
    cache={}
    def instances(name):
        if name not in cache:
            cache[name]={m[2]:m for m in re.finditer(r'(?m)^\s+(\w+)\s+([\\\w\[\].]+)\s*\(([^;]*?)\);',modules[name][2],re.S|re.M)}
        return cache[name]
    edits=defaultdict(list);wires=defaultdict(list);cells=defaultdict(list)
    moves=[];unsupported=[];seen=set()
    for index,(driver,entry) in enumerate(sorted(violations.items())):
        path=driver.split('/');module=top
        try:
            for part in path[:-2]:module=instances(module)[part][1]
            drv=instances(module)[path[-2]];pin=path[-1]
            conn=re.search(r'\.'+re.escape(pin)+r'\s*\(\s*([\w\\\[\].]+)\s*\)',drv[3])
            if not conn:raise ValueError('Driver connection unresolved')
            net=conn[1];key=(module,net)
            if key in seen:raise ValueError('Driver net repeated')
            refs=len(re.findall(r'(?m)^\s+'+re.escape(module)+r'\s+[\\\w\[\].]+\s*\(',text))
            if refs!=(0 if module==top else 1):raise ValueError(f'Shared module definition, {refs} references')
            loads=[]
            for name,inst in instances(module).items():
                for c in re.finditer(r'\.(\w+)\s*\(\s*('+re.escape(net)+r')\s*\)',inst[3]):
                    if name==path[-2] and c[1]==pin:continue
                    loads.append((name,c[1],inst.start(3)+c.start(2),inst.start(3)+c.end(2)))
            if len(loads)!=entry['actual']:raise ValueError(f'Actual sink count {len(loads)} != PT {entry["actual"]}')
            limit=min(int(entry['limit']),24)
            if len(loads)>2*(limit-1):raise ValueError('Requires additional fanout-tree levels; retained for review')
            chosen=loads[:len(loads)//2];name=f'v21_eco_fanout_{index}'
            if name in text:raise ValueError('Generated net collision')
            wires[module].append(name);cells[module].append(f'  BUFFD2BWP7T40P140 {name}_buf ( .I({net}), .Z({name}) );')
            for _,_,a,b in chosen:edits[module].append((a,b,name))
            seen.add(key)
            moves.append(dict(driver=driver,module=module,net=net,required=entry['limit'],optimization_limit=limit,actual=entry['actual'],reports=entry['reports'],moved_loads=[f'{x[0]}/{x[1]}' for x in chosen],buffer='BUFFD2BWP7T40P140',newnet=name))
        except (KeyError,ValueError,IndexError,TypeError) as error:
            unsupported.append(dict(driver=driver,reason=str(error),reports=entry['reports']))
    manifest=dict(source=str(netlist),source_sha256=digest(netlist),moves=moves,unsupported=unsupported)
    (output/'eco_manifest.json').write_text(json.dumps(manifest,indent=2))
    if not moves:raise RuntimeError('No eligible measured fanout violation')
    replacements=[]
    for module,changes in edits.items():
        start,end,body=modules[module]
        for a,b,name in sorted(changes,reverse=True):body=body[:a]+name+body[b:]
        pos=body.index(');')+2
        body=body[:pos]+'\n'+''.join(f'  wire {n};\n' for n in wires[module])+body[pos:]
        body=body.replace('endmodule','\n'.join(cells[module])+'\nendmodule')
        replacements.append((start,end,body))
    fixed=text
    for start,end,body in sorted(replacements,reverse=True):fixed=fixed[:start]+body+fixed[end:]
    inp=output/'netlist/eco_input.v';inp.write_text(fixed)
    manifest['eco_input_sha256']=digest(inp)
    (output/'eco_manifest.json').write_text(json.dumps(manifest,indent=2))
    shutil.copy2(source/'top.txt',output/'top.txt')
    shutil.copy2(source/'netlist/design.svf',output/'netlist/design.svf')
    lib=next(Path(os.environ.get("V21_PDK_ROOT", Path.home() / "pdk/TSMC28/standard_cell_rvt")).rglob('tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db')).parent
    os.environ.update(V21_ECO_OUT=str(output),V21_ECO_SCOPE=scope,V21_ECO_VARIANT=variant+'_eco',V21_ECO_SDC=str(source/'netlist/design.sdc'),V21_LIB=str(lib))
    execute(['dc_shell','-f',ROOT/'asic/v21/fanout.tcl'],output,output/'dc.log')
    if 'V21_SYNTH_COMPLETE' not in (output/'dc.log').read_text():raise RuntimeError(output)
    manifest['final_netlist_sha256']=digest(output/'netlist/design.v')
    (output/'eco_manifest.json').write_text(json.dumps(manifest,indent=2))
    return variant+'_eco'


if __name__=='__main__':
    repair(Path(sys.argv[1]).resolve(),sys.argv[2],sys.argv[3])
