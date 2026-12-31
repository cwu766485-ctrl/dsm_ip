"""Express the unchanged block-boundary I/O budgets in ICC2 propagated-clock semantics."""
import json
import re
import sys
from pathlib import Path
from run import digest


def main(source,output):
    original=source.read_text()
    # ICC2 otherwise adds the internal CTS network latency to an external
    # launch/capture modeled at the block clock port. Preserve the original
    # numeric I/O delays and reference clocks, and make this boundary explicit.
    pattern=r'(?m)^(\s*set_(?:input|output)_delay)(?!\s+-network_latency_included\b)\s+'
    transformed,count=re.subn(pattern,r'\1 -network_latency_included ',original)
    if not count:raise RuntimeError('No I/O delay commands in source SDC')
    output.write_text(transformed)
    commands=[];pending=''
    for line in transformed.splitlines():
        if pending or re.match(r'^\s*set_(?:input|output)_delay\b',line):
            pending+=line+'\n'
            if not line.rstrip().endswith('\\'):
                commands.append(pending);pending=''
    if pending or len(commands)!=count:raise RuntimeError('Incomplete I/O delay extraction')
    output.with_name('boundary_io.tcl').write_text(''.join(commands))
    output.with_suffix('.json').write_text(json.dumps(dict(source=str(source),source_sha256=digest(source),physical_sdc_sha256=digest(output),io_delays=count,change='Explicit network-latency-included boundary semantics; original delays and clocks retained'),indent=2))


if __name__=='__main__':main(Path(sys.argv[1]),Path(sys.argv[2]))
