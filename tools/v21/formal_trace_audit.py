"""Export the actual auto-abstraction trace and replay it in the concrete RTL model."""
import json
import os
import re
import sys
from pathlib import Path
from run import ROOT, digest, execute


def main(out):
    base=ROOT/'asic/v21/sec_depth.tcl';template=base.read_text()
    trace=out/'formal_auto_trace'/'abstract_export';concrete=out/'formal_auto_trace'/'concrete_replay';trace.mkdir(parents=True);concrete.mkdir(parents=True)
    props='ef1_sec.a_payload ef1_sec.c_nonzero_64'
    text=template.replace('set_fml_appmode FPV','set_fml_appmode FPV\nset_fml_var fml_auto_abstraction true').replace('report_fv -list > $out/properties.txt',f'''report_fv -list > $out/properties.txt
save_trace -props {{{props}}} -full -dir $out/saved_trace
fvtrace -composite -property ef1_sec.a_payload -file $out/payload.fsdb
fvtrace -composite -property ef1_sec.c_nonzero_64 -file $out/cover.fsdb''')
    script=trace/'attempt.tcl';script.write_text(text)
    os.environ.update(V21_ROOT=str(ROOT),V21_IMPL='1',V21_FORMAL_OUT=str(trace),V21_FORMAL_DEPTH='80')
    execute(['vc_static_shell','-f',script],trace,trace/'formal.log')
    for f in ('payload.fsdb','cover.fsdb','properties.txt'):
        if not (trace/f).is_file():raise RuntimeError(f'Missing actual trace export {f}')
    os.environ.update(V21_FORMAL_OUT=str(concrete),V21_FORMAL_DEPTH='5',V21_TRACE_DIR=str(trace))
    anchor=f'check_fv -block -property {{{props}}}'
    text=template.replace(anchor,'''replay_trace_fsdb -file $::env(V21_TRACE_DIR)/payload.fsdb -property ef1_sec.a_payload
replay_trace_fsdb -file $::env(V21_TRACE_DIR)/cover.fsdb -property ef1_sec.c_nonzero_64
report_fv -list > $out/replay_properties.txt
'''+anchor)
    script=concrete/'attempt.tcl';script.write_text(text)
    (concrete/'source_manifest.json').write_text(json.dumps(dict(template=digest(base),attempt=digest(script),abstract_payload_fsdb=digest(trace/'payload.fsdb'),abstract_cover_fsdb=digest(trace/'cover.fsdb'),mode='Concrete RTL, automatic abstraction disabled, native FSDB replay includes recorded internal assignments, same proof harness',depth=5),indent=2))
    execute(['vc_static_shell','-f',script],concrete,concrete/'formal.log')


def a0_pipeline(out):
    base=ROOT/'asic/v21/a0_pipeline.tcl';template=base.read_text()
    trace=out/'formal_auto_trace'/'a0_abstract_export';concrete=out/'formal_auto_trace'/'a0_concrete_replay'
    trace.mkdir(parents=True);concrete.mkdir(parents=True)
    text=template.replace('set_fml_appmode FPV','set_fml_appmode FPV\nset_fml_var fml_auto_abstraction true').replace('fml_max_time 3m','fml_max_time 12m').replace('fml_property_time_limit 90s','fml_property_time_limit 300s').replace('report_fv -list > $out/properties.txt','report_fv -list > $out/properties.txt\nsave_trace -dir $out/saved_trace')
    script=trace/'attempt.tcl';script.write_text(text)
    os.environ.update(V21_ROOT=str(ROOT),V21_IMPL='0',V21_FORMAL_OUT=str(trace))
    execute(['vc_static_shell','-f',script],trace,trace/'formal.log')
    a0_replay(out,concrete)


def a0_replay(out,concrete):
    base=ROOT/'asic/v21/a0_pipeline.tcl';template=base.read_text()
    trace=out/'formal_auto_trace'/'a0_abstract_export';saved=trace/'saved_trace'
    if not (saved/'trc_prop_map.xml').is_file():raise RuntimeError('No saved A0 traces')
    properties=re.findall(r'^\s*\[\s*\d+\]\s+falsified.*?\s+-\s+(a0_pipeline\.\S+)$',(trace/'properties.txt').read_text(),re.M)
    if len(properties)!=512:raise RuntimeError(f'Expected 512 reported local abstract failures, got {len(properties)}')
    concrete.mkdir(exist_ok=True)
    os.environ.update(V21_ROOT=str(ROOT),V21_IMPL='0',V21_FORMAL_OUT=str(concrete),V21_TRACE_DIR=str(saved))
    command='replay_trace -property {'+' '.join(properties)+'} -dir $::env(V21_TRACE_DIR)'
    text=template.replace('check_fv -block',command+"\nreport_fv -list > $out/replay_properties.txt\nset_fml_var fml_max_proof_depth 5\ncheck_fv -block")
    script=concrete/'attempt.tcl';script.write_text(text)
    (concrete/'source_manifest.json').write_text(json.dumps(dict(template=digest(base),attempt=digest(script),trace_map_sha256=digest(saved/'trc_prop_map.xml'),properties=len(properties),mode='Actual native concrete RTL replay of all saved abstract local-property traces',depth=5),indent=2))
    execute(['vc_static_shell','-f',script],concrete,concrete/'formal.log')


if __name__=='__main__':
    out=Path(sys.argv[1]).resolve()
    if len(sys.argv)>2 and sys.argv[2]=='A0':a0_pipeline(out)
    elif len(sys.argv)>2 and sys.argv[2]=='A0_REPLAY':a0_replay(out,out/'formal_auto_trace'/'a0_concrete_replay_retry')
    else:main(out)
