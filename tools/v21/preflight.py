"""Recreate isolated source and input snapshots from the pinned V2.0 tree."""
import csv,hashlib,json,os,shutil,subprocess,tempfile,zipfile
from pathlib import Path
from run import ROOT,digest
BASE='e470bad01000c4dbb4340f4fbad98820c42a692e'

def git(root,*args):return subprocess.check_output(['git','-C',str(root),*args])

def prepare(out,source):
    source=source or ROOT.parent/'dsm_ip_v2_research';source=source.resolve()
    if git(source,'rev-parse','HEAD').decode().strip()!=BASE or git(source,'branch','--show-current').decode().strip()!='dsm_v2.0_research':raise RuntimeError('Unexpected research source')
    if git(ROOT,'branch','--show-current').decode().strip()!='dsm_v2.1_ef1_g8_integration':raise RuntimeError('Unexpected destination branch')
    p=out/'phase0';p.mkdir();inp=p/'inputs';inp.mkdir();snap=Path(tempfile.mkdtemp(prefix='dsm_v21_phase0_',dir=ROOT.parent));snap.chmod(0o700)
    for tree,label in ((source,'research'),(ROOT.parent/'dsm_ip','release')):
        d=snap/label;d.mkdir();
        for name,cmd in [('status',('status','--porcelain=v1','-uall')),('head',('rev-parse','HEAD')),('unstaged.patch',('diff','--binary')),('staged.patch',('diff','--cached','--binary')),('worktrees',('worktree','list','--porcelain'))]:(d/name).write_bytes(git(tree,*cmd))
        paths=set(git(tree,'ls-files','--others','--exclude-standard','-z').decode().split('\0')) | set(git(tree,'diff','HEAD','--name-only','-z').decode().split('\0'));paths.discard('')
        checks={}
        for rel in sorted(paths):
            f=tree/rel;q=d/'files'/rel;q.parent.mkdir(parents=True,exist_ok=True)
            if f.is_symlink():q.symlink_to(f.readlink());checks[rel]={'symlink':str(f.readlink())}
            elif f.is_file():shutil.copy2(f,q);checks[rel]=digest(q)
        (d/'sha256.json').write_text(json.dumps(checks,indent=2))
        metadata=p/(label+'_source');metadata.mkdir()
        shutil.copy2(d/'status',metadata/'status.txt');shutil.copy2(d/'sha256.json',metadata/'sha256.json')
    entry=source/'runs/dsm_v21_entry/entry.n45iHYhX';r2=source/'runs/dsm_v20_round2/20261219-231112-e470bad-r2'
    prot=json.loads((entry/'protected_before.json').read_text());bad=[]
    for rel,want in prot.items():
        f=source/rel;actual={'symlink':str(f.readlink())} if f.is_symlink() else digest(f) if f.is_file() else None
        if want!=actual:bad.append(rel)
    if bad:raise RuntimeError(f'Research protected mismatch {bad}')
    historical=[entry/'handoff/DSM_V21_Entry_Feedback.zip',r2/'handoff/DSM_V20_Round2_Feedback.zip']
    expected=['9bb3e078b9c4b11786b9682cc6931663c4859ab383417831d24621fcc4cb2b59','eb400cc17d399158914c5cc5f9f4470bf5be97ad7b47d0f7d322a80b5072343e']
    checked=0
    for artifact,want in zip(historical,expected):
        if digest(artifact)!=want:raise RuntimeError(f'Historical archive hash mismatch {artifact.name}')
        with zipfile.ZipFile(artifact) as z:
            if z.testzip() is not None:raise RuntimeError(f'Historical archive corrupt {artifact.name}')
            checked+=len(z.namelist())-1
        shutil.copy2(artifact,inp/artifact.name)
        (inp/(artifact.name+'.sha256')).write_text(want+'  '+artifact.name+'\n')
    for artifact in (Path(os.environ.get('V21_TASKBOOK','/mnt/e/下载/DSM_V2.1_EF1_G8_Codex.md')),ROOT.parent/'dsm_ip/docs/DSM_V2_Research_Review_CN.md'):
        if artifact.is_file():shutil.copy2(artifact,inp/artifact.name)
    inputs=[r2/'local_cases.csv']+[x for x in (r2/'comm').glob('*/d0.mem') if x.parent.name in {f'b{b}_r{r}_s{s}_g16384' for b,r,s in [(b,r,s) for b in (20,100) for r in (2800,4500,6500) for s in (2000,2001)]+[(20,4500,2013),(20,4500,2018),(20,6500,2010),(20,6500,2025)]}]
    rows=[]
    for f in inputs:
        q=inp/f.relative_to(r2);q.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(f,q);q.chmod(0o444);rows.append([str(f),str(q),f.stat().st_size,digest(q)])
    crit=inp/'stress_high_papr';crit.mkdir()
    for f in (r2/'comm/stress_high_papr').glob('*'):
        if f.name in ('reference.npz','d0.mem','d1_packed.csv','d4_packed.csv'):q=crit/f.name;shutil.copy2(f,q);q.chmod(0o444);rows.append([str(f),str(q),f.stat().st_size,digest(q)])
    with (p/'inputs.csv').open('w') as f:w=csv.writer(f);w.writerow(['original','copy','bytes','sha256']);w.writerows(rows)
    archive=p/'a0_source.tar'
    with archive.open('wb') as f:subprocess.run(['git','-C',str(source),'archive',BASE],stdout=f,check=True)
    frozen=p/'a0_frozen';frozen.mkdir();subprocess.run(['tar','-xf',archive,'-C',frozen],check=True)
    (p/'preflight.json').write_text(json.dumps({'baseline':BASE,'source':str(source),'snapshot':str(snap),'protected_objects':len(prot),'protected_research_matches':len(prot),'historical_entry_sha256':expected[0],'historical_artifacts_checked':checked,'branch':'dsm_v2.1_ef1_g8_integration','worktree':str(ROOT),'research_files_copied':len(json.loads((p/'research_source/sha256.json').read_text())),'release_dirty_files_preserved':len(json.loads((p/'release_source/sha256.json').read_text())),'archive_sha256':digest(archive),'status':'PASS'},indent=2))
