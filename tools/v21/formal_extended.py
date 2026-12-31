"""Longer, isolated retries of actual RTL proof tasks that did not converge."""
import json
import os
import sys
from pathlib import Path
from run import ROOT, digest, execute

CASES={'A0_pipeline':('a0_pipeline.tcl','0',None), 'K4_pipeline':('pipeline.tcl','2',None), 'G8_sec':('sec_depth.tcl','1','80')}


def main(out,case,strategy="extended"):
    if strategy not in ("extended","auto_abstraction"):raise ValueError(strategy)
    script_name,impl,depth=CASES[case]
    template=ROOT/'asic/v21'/script_name
    d=out/('formal_extended' if strategy=='extended' else 'formal_auto')/case;d.mkdir(parents=True)
    script=d/'attempt.tcl'
    text=template.read_text().replace('fml_max_time 3m','fml_max_time 12m').replace('fml_property_time_limit 90s','fml_property_time_limit 300s')
    if strategy=='auto_abstraction':text=text.replace('set_fml_appmode FPV','set_fml_appmode FPV\nset_fml_var fml_auto_abstraction true')
    script.write_text(text)
    (d/'source_manifest.json').write_text(json.dumps(dict(template=script_name,template_sha256=digest(template),attempt_sha256=digest(script),impl=impl,depth=depth,global_time='12m',property_time='300s',memory='2GB',strategy=strategy),indent=2))
    os.environ.update(V21_ROOT=str(ROOT),V21_IMPL=impl,V21_FORMAL_OUT=str(d))
    if depth:os.environ['V21_FORMAL_DEPTH']=depth
    execute(['vc_static_shell','-f',script],d,d/'formal.log')
    if not (d/'properties.txt').is_file():raise RuntimeError('No proof report produced')


if __name__=='__main__':main(Path(sys.argv[1]).resolve(),sys.argv[2],sys.argv[3] if len(sys.argv)>3 else 'extended')
