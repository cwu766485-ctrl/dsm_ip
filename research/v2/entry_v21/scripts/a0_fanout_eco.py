"""Split the two actual A0 four-branch reset fanout violations on a new mapped netlist."""
from pathlib import Path
import hashlib,json,re,sys
run=Path(sys.argv[1]);base=run/'synthesis/four/A0';out=run/'synthesis/four/A0_eco';out.mkdir(parents=True,exist_ok=False);(out/'netlist').mkdir();(out/'reports').mkdir()
source=base/'netlist/design.v';text=source.read_text();top=(base/'top.txt').read_text().strip()
mod=re.search(r'\bmodule\s+'+re.escape(top)+r'\s*\(.*?endmodule',text,re.S)[0]
core=re.search(r'\b(\w+)\s+g_branch_0__g_order1_u_tid\s*\(',mod)[1]
m=re.search(r'\bmodule\s+'+re.escape(core)+r'\s*\(.*?endmodule',text,re.S);original=m[0];edited=original;changes=[]
for net in ('n2919','n2922'):
    # Verify that these are the two reported max-fanout endpoints and exactly 44 CDN loads.
    assert f'g_branch_0__g_order1_u_tid/{net}' in (base/'reports/post_repair_constraints.rpt').read_text()
    loads=[]
    for inst in re.finditer(r'\b(\w+)\s+([\\\w\[\]_.]+)\s*\(([^;]+)\);',edited,re.S):
        if re.search(r'\.CDN\(\s*'+re.escape(net)+r'\s*\)',inst[3]):loads.append(inst[2])
    assert len(loads)==44,(net,len(loads))
    assert re.search(r'BUFFD2BWP7T40P140\s+\w+\s*\([^;]*?\.Z\(\s*'+net+r'\s*\)',edited,re.S),net
    new=f'v21_eco_{net}';pattern=r'\.CDN\(\s*'+re.escape(net)+r'\s*\)'
    edited,count=re.subn(pattern,f'.CDN({new})',edited,count=22);assert count==22
    header_end=edited.index(');')+2;edited=edited[:header_end]+f'\n  wire {new};\n'+edited[header_end:]
    edited=edited.replace('endmodule',f'  BUFFD2BWP7T40P140 v21_eco_buf_{net} ( .I({net}), .Z({new}) );\nendmodule')
    changes.append(dict(net=f'g_branch_0__g_order1_u_tid/{net}',old_loads=44,new_buffer='BUFFD2BWP7T40P140',moved_loads=loads[:22],new_net=new))
fixed=text[:m.start()]+edited+text[m.end():];p=out/'netlist/eco_input.v';p.write_text(fixed)
(out/'eco_manifest.json').write_text(json.dumps(dict(source=str(source),source_sha256=hashlib.sha256(source.read_bytes()).hexdigest(),eco_sha256=hashlib.sha256(p.read_bytes()).hexdigest(),changes=changes),indent=2));(out/'top.txt').write_text(top+'\n')
