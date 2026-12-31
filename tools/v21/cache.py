"""Content-verified same-run resume records, without existence-only reuse."""
import hashlib,json,os,shutil,subprocess
from pathlib import Path
from run import ROOT,digest

def key(args,out):
    h=hashlib.sha256()
    def add(label,value):h.update(label.encode()+b'\0'+str(value).encode()+b'\0')
    add('stage',(args.phase,args.variant,args.scope,args.case))
    paths=subprocess.check_output(['git','ls-files','-z','--cached','--others','--exclude-standard','--','rtl','verification','filelists','configs','tools/v21','asic/v21','asic/constraints','asic/power','integration','research/v2'],cwd=ROOT).decode().split('\0')
    for name in sorted(set(filter(None,paths))):
        p=ROOT/name
        if p.is_symlink():add(name,os.readlink(p))
        elif p.is_file():add(name,digest(p))
    inp=out/'phase0/inputs'
    if inp.exists():
        for p in sorted(inp.rglob('*')):
            if p.is_file():add(str(p.relative_to(inp)),digest(p))
    for tool in ('vcs','vc_static_shell','dc_shell','pt_shell','fm_shell','icc2_shell','fsdb2saif'):
        p=shutil.which(tool)
        if p:add(tool,(p,Path(p).stat().st_size,Path(p).stat().st_mtime_ns))
    lib=Path('/home/ray/pdk/TSMC28/standard_cell_rvt')
    if lib.exists():
        for p in sorted(lib.rglob('tcbn28hpcplusbwp7t40p140*.db')):add(str(p.relative_to(lib)),(p.stat().st_size,p.stat().st_mtime_ns))
    # Downstream stages key their selected mapped netlist, constraints and SVF.
    path=out/'synthesis'/args.scope/args.variant/'netlist'
    if args.phase in ('sta','sta_project','lec','gls','power','physical') and path.exists():
        for n in ('design.v','design.sdc','design.svf'):
            if (path/n).is_file():add(n,digest(path/n))
    return h.hexdigest()

def candidates(out,phase,variant,scope):
    from run import VARIANTS
    base=out/'synthesis'/scope/variant
    exact={
        'model':[out/'model.log'],
        'preflight':[out/'phase0/preflight.json',out/'phase0/inputs.csv',out/'phase0/a0_source.tar'],
        'comm':[out/'comm'/variant/'results.csv'],
        'synth':[base/'dc.log',base/'products.json'],
        'audit':[out/'alignment.csv',out/'uvm_cases.csv',out/'coverage_inputs.json'],
        'mutation':[out/'mutations/results.json'],
    }
    directories={
        'comm':[(out/'comm'/variant,{'.csv','.json'})],
        'rf':[(out/'rf'/variant,{'.log','.csv','.json'})],
        'synth':[(base/'netlist',{'.v','.sdc','.svf','.ddc'}),(base/'reports',{'.rpt'})],
        'sta':[(out/'pt'/scope/variant,{'.log','.rpt','.json','.txt','.sdf'})],
        'sta_project':[(out/'pt_project_sdc'/scope/variant,{'.log','.rpt','.json','.txt','.sdf'})],
        'lec':[(out/'fm'/scope/variant,{'.rpt','.json','.log'})],
        'gls':[(out/'gls'/scope/variant,{'.log','.json'})],
        'power':[(out/'power'/scope/variant,{'.rpt','.json','.log'}),(out/('gate_activity' if scope=='four' else 'activity_gate')/variant,{'.saif','.log'})],
        'physical':[(out/'physical'/scope/variant,{'.rpt','.log','.json','.spef','.sdc','.v','.sdf','.saif'})],
        'formal':[(out/'formal'/f'impl{VARIANTS[variant]}',{'.log','.txt','.json'})],
        'feedback':[(out/'formal_feedback'/f'impl{VARIANTS[variant]}',{'.log','.txt','.json'})],
        'coverage':[(out/'coverage',{'.txt','.log','.json'})],
        'lint':[(out/'lint',{'.log','.rpt','.json'})],
        'compatibility':[(out/'compatibility',{'.log','.json'})],
    }
    paths=exact.get(phase,[])
    for directory,suffixes in directories.get(phase,[]):
        paths.extend(p for p in directory.rglob('*') if p.is_file() and p.suffix in suffixes and not any(x in p.parts for x in ('csrc','simv.daidir','work')))
    return sorted(set(p for p in paths if p.is_file()))


def manifest(out,args):
    folder=out/'cache';folder.mkdir(exist_ok=True)
    return folder/f'{args.phase}.{args.variant}.{args.scope}.json'

def check(out,args,k):
    p=manifest(out,args)
    if not p.is_file():return False
    data=json.loads(p.read_text())
    return data.get('key')==k and bool(data.get('artifacts')) and all((out/n).is_file() and digest(out/n)==sha for n,sha in data['artifacts'].items())

def save(out,args,k,artifacts=None):
    paths=artifacts or candidates(out,args.phase,args.variant,args.scope)
    if paths:manifest(out,args).write_text(json.dumps({'key':k,'status':'PASS','artifacts':{str(p.relative_to(out)):digest(p) for p in paths}},indent=2))


def archive_prior(out,args):
    """Preserve a prior deterministic stage directory before a fresh attempt."""
    import datetime
    v=args.variant;scope=args.scope
    targets={
        'preflight':[out/'phase0'], 'model':[out/'model.log',out/'model.json'],
        'comm':[out/'comm'/v], 'rf':[out/'rf'/v],
        'synth':[out/'synthesis'/scope/v], 'sta':[out/'pt'/scope/v], 'sta_project':[out/'pt_project_sdc'/scope/v],
        'lec':[out/'fm'/scope/v], 'gls':[out/'gls'/scope/v],
        'power':[out/'power'/scope/v,out/('gate_activity' if scope=='four' else 'activity_gate')/v], 'physical':[out/'physical'/scope/v],
        'formal':[out/'formal'/f'impl{__import__("run").VARIANTS[v]}'],
        'mutation':[out/'mutations'],
        'feedback':[out/'formal_feedback'/f'impl{__import__("run").VARIANTS[v]}'],
        'audit':[out/'alignment.csv',out/'uvm_cases.csv',out/'coverage_inputs.json'],
        'coverage':[out/'coverage'],
        'lint':[out/'lint'],
        'compatibility':[out/'compatibility'],
    }.get(args.phase,[])
    if args.phase=='rf' and v=='A0':targets.append(out/'rf/vectors')
    stamp=datetime.datetime.now().strftime('%Y%m%d%H%M%S%f')
    for p in targets:
        if not p.exists():continue
        q=out/'previous_attempts'/f'{args.phase}.{scope}.{v}.{stamp}'/p.relative_to(out)
        q.parent.mkdir(parents=True,exist_ok=True);p.rename(q)
