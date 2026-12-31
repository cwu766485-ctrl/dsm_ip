"""Resume an interrupted ICC2 run from a verified saved physical block."""
import json
import datetime
from pathlib import Path
from run import ROOT, digest, execute


def checkpoint_files(path):
    return {str(p.relative_to(path)):digest(p) for p in sorted(path.rglob('*')) if p.is_file() and p.name!='lib.ndm.master_lock'}


FULL_STAGE_MARKERS={'floorplan':'V21_APR_FLOORPLAN_COMPLETE','placed':'V21_APR_PLACE_COMPLETE','cts':'V21_APR_CTS_COMPLETE'}
INTERMEDIATE_STAGES=('place_initial','place_drc','place_opto','place_final','cts_build','cts_route','signal_route')


def prepare(path, archived, stage, checkpointed=False):
    if stage not in FULL_STAGE_MARKERS and stage not in INTERMEDIATE_STAGES:raise ValueError(stage)
    if stage in INTERMEDIATE_STAGES:checkpointed=True
    original=archived/'design.ndm';copy=path/'design.ndm'
    hashes=checkpoint_files(original)
    if not hashes or checkpoint_files(copy)!=hashes:raise RuntimeError('Saved checkpoint copy differs')
    log=archived/'icc2.log';marker=FULL_STAGE_MARKERS.get(stage,f'V21_APR_CHECKPOINT_{stage.upper()}')
    local_log=path/'icc2.log'
    if digest(local_log)!=digest(log):raise RuntimeError('Original tool transcript differs')
    transcript=log.read_bytes();continuation=archived/'icc2_resume.log'
    if continuation.is_file() and continuation.read_bytes() not in transcript:
        transcript+=b'\n=== INTERRUPTED CONTINUATION ===\n'+continuation.read_bytes()
        previous=path/'icc2_resume.log'
        if previous.is_file():previous.rename(path/'icc2_resume_interrupted.log')
    if marker not in transcript.decode(errors='replace').splitlines() or not (copy/stage).is_dir():raise RuntimeError(f'Unverified stage {marker}')
    local_log.write_bytes(transcript)
    lock=copy/'lib.ndm.master_lock'
    if lock.is_file():lock.rename(path/('stale_checkpoint_master_lock.'+datetime.datetime.now().strftime('%Y%m%d%H%M%S%f')))
    metadata=dict(stage=stage,original_attempt=str(archived),source_manifest_sha256=digest(path/'source_manifest.json'),previous_transcript_sha256=digest(local_log),files=hashes,checkpointed=checkpointed,reason='Interrupted tool process stopped; actual saved checkpoint copied and verified.')
    (path/'resume_manifest.json').write_text(json.dumps(metadata,indent=2))


def checkpointed_text(tail):
    # Native documented stage boundaries provide recoverable checkpoints.
    # All five place and all three clock stages execute in their original
    # order with the same tool settings and constraint budgets.
    place=[]
    for phase,label in (('initial_place','place_initial'),('initial_drc','place_drc'),('initial_opto','place_opto'),('final_place','place_final'),('final_opto',None)):
        place.append(f'place_opt -from {phase} -to {phase}')
        if label:place.extend([f'save_block -as {label}',f'puts V21_APR_CHECKPOINT_{label.upper()}'])
    clock=[]
    for phase,label in (('build_clock','cts_build'),('route_clock','cts_route'),('final_opto',None)):
        clock.append(f'clock_opt -from {phase} -to {phase}')
        if label:clock.extend([f'save_block -as {label}',f'puts V21_APR_CHECKPOINT_{label.upper()}'])
    tail=tail.replace('place_opt\n','\n'.join(place)+'\n').replace('clock_opt\n','\n'.join(clock)+'\n').replace('route_auto\n','route_auto\nsave_block -as signal_route\nputs V21_APR_CHECKPOINT_SIGNAL_ROUTE\n')
    return tail


def resume(path,manifest):
    metadata=json.loads((path/'resume_manifest.json').read_text());saved=json.loads((path/'source_manifest.json').read_text())
    if not all(saved.get(k)==v for k,v in manifest.items()) or digest(path/'source_manifest.json')!=metadata['source_manifest_sha256'] or digest(path/'boundary.sdc')!=saved['physical_sdc_sha256']:
        raise RuntimeError('Resume inputs differ from prior experiment')
    if checkpoint_files(path/'design.ndm')!=metadata['files']:raise RuntimeError('Saved database changed before resume')
    if digest(path/'icc2.log')!=metadata['previous_transcript_sha256']:raise RuntimeError('Saved transcript changed before resume')
    stage=metadata['stage'];original=(ROOT/'asic/v21/apr_v2.tcl').read_text()
    start={'floorplan':'place_opt\n','placed':'clock_opt\n','cts':'# Reapply unchanged block-port budgets after clock-tree propagation.\n'}.get(stage,'place_opt\n')
    if original.count(start)!=1:raise RuntimeError('Resume anchor differs')
    pvt=next(line for line in original.splitlines() if line.startswith('set pvt_cases '))
    header=f'''set out $::env(V21_APR_OUT)
set_host_options -max_cores 4
open_lib $out/design.ndm
open_block {stage}
set_svf $out/apr_resume.svf
{pvt}
redirect -file $out/resume_pvt.rpt {{report_pvt}}
redirect -file $out/resume_legality.rpt {{check_legality -verbose}}
puts V21_APR_RESUME_{stage.upper()}
'''
    tail=start+original.split(start,1)[1]
    if metadata.get('checkpointed'):
        tail=checkpointed_text(tail)
        if stage in INTERMEDIATE_STAGES:
            marker=f'puts V21_APR_CHECKPOINT_{stage.upper()}\n'
            if tail.count(marker)!=1:raise RuntimeError('Intermediate checkpoint continuation anchor differs')
            tail=tail.split(marker,1)[1]
    script=path/'resume.tcl';script.write_text(header+tail)
    execute(['icc2_shell','-f',script],path,path/'icc2_resume.log')
    if 'V21_APR_ROUTE_COMPLETE' not in (path/'icc2_resume.log').read_text().splitlines():raise RuntimeError('Resumed route did not complete')
    with (path/'icc2.log').open('ab') as transcript:
        transcript.write(b'\n=== HOST RESTART: VERIFIED SAVED BLOCK CONTINUATION ===\n')
        transcript.write((path/'icc2_resume.log').read_bytes())


if __name__=='__main__':
    import sys
    prepare(Path(sys.argv[1]).resolve(),Path(sys.argv[2]).resolve(),sys.argv[3],'--checkpointed' in sys.argv[4:])
