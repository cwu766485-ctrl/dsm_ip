"""Extract DC console stage-end estimates, preserving exact report sources."""
import csv
import re
import sys
from pathlib import Path


def main(out):
    rows=[]
    commands={'compile_ultra -no_autoungroup -gate_clock':'initial_compile','compile_ultra -incremental':'incremental_compile','compile -incremental -only_hold_time':'hold_repair','compile -incremental -only_design_rule':'design_rule_repair'}
    for log in sorted((out/'synthesis').glob('*/*/dc.log')):
        scope,variant=log.relative_to(out/'synthesis').parts[:2]
        if 'V21_SYNTH_COMPLETE' not in log.read_text(errors='replace'):continue
        stage=None;last=None
        for line_no,line in enumerate(log.open(errors='replace'),1):
            command=line.strip()
            if command in commands:
                if stage and last:rows.append(dict(scope=scope,variant=variant,stage=stage,area_console_um2=last[2],elapsed=last[1],source_line=last[0],evidence=str(log.relative_to(out))))
                stage=commands[command];last=None
            match=re.match(r'^\s*(\d+:\d+:\d+)\s+(\d+\.\d+)\s+',line)
            if stage and match:last=(line_no,match[1],match[2])
        if stage and last:rows.append(dict(scope=scope,variant=variant,stage=stage,area_console_um2=last[2],elapsed=last[1],source_line=last[0],evidence=str(log.relative_to(out))))
    if rows:
        with (out/'synthesis_stage_trace.csv').open('w') as f:w=csv.DictWriter(f,rows[0].keys());w.writeheader();w.writerows(rows)


if __name__=='__main__':main(Path(sys.argv[1]).resolve())
