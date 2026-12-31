"""Targeted gate-only fanout split using actual PrimeTime violating driver pins."""
from collections import defaultdict
from pathlib import Path
import hashlib,json,re,sys
run=Path(sys.argv[1]);scope=sys.argv[2];variant=sys.argv[3];base=run/'synthesis'/scope/variant;out=run/'synthesis'/scope/(variant+'_eco');out.mkdir(parents=True,exist_ok=False);(out/'netlist').mkdir();(out/'reports').mkdir()
source=base/'netlist/design.v';text=source.read_text();top=(base/'top.txt').read_text().strip()
report=run/'pt'/scope/variant/'ssg0p81vm40c/constraints.rpt';violations=[];section=False
for line in report.read_text().splitlines():
    if line.strip()=='max_fanout':section=True;continue
    if section and line.strip() and re.match(r'^\s*max_\w+\s*$',line):section=False
    if section:
        m=re.match(r'^\s*(\S+)\s+([\d.]+)\s+([\d.]+)\s+(-[\d.]+)\s+\(VIOLATED\)',line)
        if m:violations.append((m[1],float(m[2]),float(m[3])))
assert violations,'no max_fanout violations'
modules={m[1]:(m.start(),m.end(),m[0]) for m in re.finditer(r'(?m)^[ \t]*module\s+(\w+)\s*\([^;]*?\);.*?^[ \t]*endmodule',text,re.S|re.M)};assert top in modules
cache={}
def instances(name):
    if name not in cache:
        body=modules[name][2];cache[name]={m[2]:m for m in re.finditer(r'(?m)^\s+(\w+)\s+([\\\w\[\].]+)\s*\(([^;]*?)\);',body,re.S|re.M)}
    return cache[name]
patch=defaultdict(list);new_wires=defaultdict(list);new_cells=defaultdict(list);moves=[];seen=set();unsupported=[]
for index,(driver,limit,actual) in enumerate(violations):
    path=driver.split('/');module=top
    try:
        for part in path[:-2]:module=instances(module)[part][1]
        drv=instances(module)[path[-2]];pin=path[-1]
        conn=re.search(r'\.'+re.escape(pin)+r'\s*\(\s*([\w\\\[\].]+)\s*\)',drv[3]);assert conn,'driver net cannot be resolved';net=conn[1]
        assert (module,net) not in seen,'driver net repeated';seen.add((module,net))
        # A shared definition must not be changed silently for other hierarchy instances.
        refs=len(re.findall(r'(?m)^\s+'+re.escape(module)+r'\s+[\\\w\[\].]+\s*\(',text));assert refs==1,(module,refs)
        loads=[]
        for inst_name,inst in instances(module).items():
            for c in re.finditer(r'\.(\w+)\s*\(\s*('+re.escape(net)+r')\s*\)',inst[3]):
                if inst_name==path[-2] and c[1]==pin:continue
                loads.append((inst_name,c[1],inst.start(3)+c.start(2),inst.start(3)+c.end(2)))
        assert len(loads)==int(actual),(driver,len(loads),actual)
        assert actual>limit and actual<=2*(limit-1),('fanout not suitable for one split',actual,limit)
        # Keep one buffer input plus remaining sinks below the original limit, and limit its output load.
        chosen=loads[:len(loads)//2];name=f'v21_eco_fanout_{index}';new_wires[module].append(name)
        new_cells[module].append(f'  BUFFD2BWP7T40P140 {name}_buf ( .I({net}), .Z({name}) );')
        for _,_,a,b in chosen:patch[module].append((a,b,name))
        moves.append(dict(driver=driver,module=module,net=net,required=limit,actual=actual,moved_loads=[f'{x[0]}/{x[1]}' for x in chosen],buffer='BUFFD2BWP7T40P140',newnet=name))
    except (KeyError,AssertionError,TypeError) as e:unsupported.append(dict(driver=driver,reason=str(e)))
if not moves:print(json.dumps(unsupported[:10],indent=2),flush=True)
assert moves,'no supported fanout violations';changes=[]
for module,edits in patch.items():
    start,end,body=modules[module]
    for a,b,new in sorted(edits,reverse=True):body=body[:a]+new+body[b:]
    i=body.index(');')+2;body=body[:i]+'\n'+''.join(f'  wire {x};\n' for x in new_wires[module])+body[i:];body=body.replace('endmodule','\n'.join(new_cells[module])+'\nendmodule');changes.append((start,end,body))
fixed=text
for a,b,new in sorted(changes,reverse=True):fixed=fixed[:a]+new+fixed[b:]
p=out/'netlist/eco_input.v';p.write_text(fixed);(out/'top.txt').write_text(top+'\n');(out/'eco_manifest.json').write_text(json.dumps(dict(source=str(source),source_sha256=hashlib.sha256(source.read_bytes()).hexdigest(),eco_sha256=hashlib.sha256(p.read_bytes()).hexdigest(),violation_report=str(report),moves=moves,unsupported=unsupported),indent=2));print('fanout ECO moved',len(moves),'nets; unsupported',len(unsupported))
