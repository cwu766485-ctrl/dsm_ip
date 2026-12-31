"""Check that ICC2's empty clock-gate wrappers cannot drive signal outputs."""
import json
import re
import sys
from pathlib import Path
from run import digest


def audit(netlist):
    text=netlist.read_text()
    modules=dict(re.findall(r'(?ms)^module (SNPS_CLOCK_GATE_HIGH_\w+)\s*\((.*?)endmodule',text))
    empty=set()
    for name,body in modules.items():
        declarations=body.split(';',1)[1]
        if all(not part.strip() or re.match(r'^(?:input|output|inout|wire)\b',part.strip()) for part in declarations.split(';')):
            empty.add(name)
    instances=re.findall(r'(?ms)^\s*(SNPS_CLOCK_GATE_HIGH_\w+)\s+(\S+)\s*\((.*?)\)\s*;',text)
    missing=[name for module,name,_ in instances if module not in modules]
    empty_outputs=[name for module,name,ports in instances if module in empty and re.search(r'\.ENCLK\s*\(\s*[^)\s]',ports)]
    connected_active=[name for module,name,ports in instances if module not in empty and re.search(r'\.ENCLK\s*\(\s*[^)\s]',ports)]
    fillers=re.findall(r'(?ms)^\s*(FILL\w*BWP7T40P140)\s+(\S+)\s*\((.*?)\)\s*;',text)
    filler_signal=[name for _,name,ports in fillers if re.search(r'\.(?!VDD\b|VSS\b|VDDP\b|VSSP\b)\w+\s*\(\s*[^)\s]',ports)]
    return dict(netlist_sha256=digest(netlist),clock_gate_modules=len(modules),clock_gate_instances=len(instances),empty_clock_gate_modules=len(empty),empty_clock_gate_instances=sum(module in empty for module,_,_ in instances),empty_clock_gate_outputs_connected=empty_outputs,real_clock_gate_outputs_connected=len(connected_active),missing_clock_gate_modules=missing,filler_instances=len(fillers),filler_signal_connections=filler_signal,status='PASS' if not empty_outputs and not missing and not filler_signal else 'OPEN')


if __name__=='__main__':
    path=Path(sys.argv[1]);result=audit(path);target=path.parent/'routed_netlist_audit.json';target.write_text(json.dumps(result,indent=2));print(json.dumps(result));sys.exit(result['status']!='PASS')
