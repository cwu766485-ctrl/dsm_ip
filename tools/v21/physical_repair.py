"""Run a separate incremental signal-DRC repair on a completed routed block."""
import json
import os
import re
import shutil
import sys
from pathlib import Path
from run import ROOT, digest, execute
from physical import evaluate_routed
from physical_resume import checkpoint_files


def main(original):
    source=json.loads((original/'source_manifest.json').read_text())
    scope=source['scope'];variant=source['variant'];mode=source['mode'];implementation=source['implementation']
    report=original/'route_check.rpt'
    before=re.search(r'Total number of DRCs =\s*(\d+)',report.read_text())
    if not before or int(before[1])==0:return
    products=json.loads((original/'physical_products.json').read_text())
    if any(not (original/name).is_file() or digest(original/name)!=value for name,value in products.items()):raise RuntimeError('Original routed products differ')
    out=original.parents[3];p=original.parent/(mode+'_signal_repair1');p.mkdir()
    mapped=out/'synthesis'/scope/implementation;top=(mapped/'top.txt').read_text().strip()
    for name in ('source_manifest.json','boundary.sdc','boundary.json','boundary_io.tcl','pin_constraints.txt','apr.svf','apr_resume.svf'):
        if (original/name).is_file():shutil.copy2(original/name,p/name)
    shutil.copytree(original/'design.ndm',p/'design.ndm')
    hashes=checkpoint_files(original/'design.ndm')
    if checkpoint_files(p/'design.ndm')!=hashes:raise RuntimeError('Routed database copy differs')
    lock=p/'design.ndm/lib.ndm.master_lock'
    if lock.is_file():lock.rename(p/'stale_checkpoint_master_lock')
    (p/'repair_manifest.json').write_text(json.dumps(dict(original=str(original),original_products_sha256=digest(original/'physical_products.json'),signal_drc_before=int(before[1]),checkpoint_hashes=hashes),indent=2))
    original_tcl=(ROOT/'asic/v21/apr_v2.tcl').read_text()
    pvt=next(line for line in original_tcl.splitlines() if line.startswith('set pvt_cases '))
    start='redirect -file $out/route_qor.rpt {report_qor}\n'
    if original_tcl.count(start)!=1:raise RuntimeError('Unexpected route export anchor')
    script=p/'repair.tcl';script.write_text(f'''set out $::env(V21_APR_OUT)
set_host_options -max_cores 4
open_lib $out/design.ndm
open_block routed
set_svf $out/apr_repair.svf
{pvt}
route_detail -incremental true
redirect -file $out/route_legality.rpt {{check_legality -verbose}}
puts V21_APR_SIGNAL_REPAIR_COMPLETE
save_block -as repaired
'''+start+original_tcl.split(start,1)[1])
    os.environ.update(V21_APR_OUT=str(p))
    execute(['icc2_shell','-f',script],p,p/'icc2.log')
    pdk=Path('/home/ray/pdk/TSMC28');pin_ref=out/'physical'/scope/'A0'/'F'/'pin_constraints.txt'
    errors=evaluate_routed(out,scope,variant,mode,p,pdk,mapped,top,implementation,pin_ref)
    after=re.search(r'Total number of DRCs =\s*(\d+)',(p/'route_check.rpt').read_text())
    (p/'repair_comparison.json').write_text(json.dumps(dict(before=int(before[1]),after=int(after[1]) if after else None,stage_errors=errors),indent=2))
    if errors:raise RuntimeError(errors)


if __name__=='__main__':main(Path(sys.argv[1]).resolve())
