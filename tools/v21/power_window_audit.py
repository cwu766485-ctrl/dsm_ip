"""Audit equal business windows and checked vectors for the measured gate activity."""
import csv
import json
from pathlib import Path
from run import digest


def vectors(out,scope,variant,scene,window):
    if scene=='idle_muted':return {}
    if window.get('vector_sha256'):return window['vector_sha256']
    if scope=='four':
        root=out/'gate_activity'/variant;tag='high_papr' if scene=='high_papr' else 'normal'
        return {p.name:digest(p) for p in root.glob(tag+'_*.mem')}
    root=out/'activity/high_papr' if scene=='high_papr' else out/'rf/vectors/qam'
    return {p.name:digest(p) for p in root.glob('*.mem')}


def audit(out):
    results=[];entries={}
    for path in sorted((out/'power').glob('*/*/*/window.json')):
        scope,variant,scene=path.relative_to(out/'power').parts[:3]
        window=json.loads(path.read_text());vector_hashes=vectors(out,scope,variant,scene,window)
        if not (path.parent/'power_summary.rpt').is_file():continue
        entries[scope,variant,scene]=(window,vector_hashes)
    for (scope,variant,scene),(window,hashes) in entries.items():
        base_variant='A0_eco' if (scope,'A0_eco',scene) in entries else 'A0'
        baseline=entries.get((scope,base_variant,scene))
        if baseline:
            b,h=baseline
            vector_match=hashes==h and bool(hashes or scene=='idle_muted')
            duration_match=window['duration_fs']==b['duration_fs']
            count_match=window['payload_words']==b['payload_words']
            state='MATCH' if vector_match and duration_match and count_match else 'DIFF'
        else:
            state='OPEN';vector_match=duration_match=count_match=None
        results.append(dict(scope=scope,variant=variant,scene=scene,baseline=base_variant,duration_fs=window['duration_fs'],payload_words=window['payload_words'],vectors=json.dumps(hashes,sort_keys=True),vector_match=vector_match,duration_match=duration_match,count_match=count_match,status=state))
    return results
