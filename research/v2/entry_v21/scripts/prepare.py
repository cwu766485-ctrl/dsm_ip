"""Fresh run backup, protected file hashes and Round 2 provenance."""
import hashlib,json,shutil,subprocess,sys,zipfile
from pathlib import Path
root=Path(__file__).resolve().parents[4];run=Path(sys.argv[1]);backup=run/'backup';backup.mkdir()
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def git(*args):return subprocess.check_output(['git','-C',str(root),*args])
assert git('branch','--show-current').decode().strip()=='dsm_v2.0_research'
for name,args in [('git_before.txt',('status','--short','--branch')),('worktrees.txt',('worktree','list','--porcelain')),('unstaged.patch',('diff','--binary')),('staged.patch',('diff','--cached','--binary'))]:(backup/name).write_bytes(git(*args))
shutil.copytree(root/'research',backup/'research',ignore=shutil.ignore_patterns('__pycache__','.pytest_cache','entry_v21'))
for name in ('docs/UPDATE_LOG.md','docs/exec-plans/active/execution-frontier.md'):
    dst=backup/name;dst.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(root/name,dst)
r2=root/'runs/dsm_v20_round2/20261219-231112-e470bad-r2/handoff/DSM_V20_Round2_Feedback.zip';user_csv=root.parent/'dsm_ip/docs/DSM_V20_STEP_Paired_Audit.csv'
for p in (r2,user_csv):shutil.copy2(p,backup/p.name)
with zipfile.ZipFile(r2) as z:
    assert z.testzip() is None
    manifest=json.loads(z.read('manifest.json'))
    for name,digest in manifest['artifact_sha256'].items():assert hashlib.sha256(z.read(name)).hexdigest()==digest,name
    for name,digest in manifest['source_hashes'].items():assert sha(root/name)==digest,name
    for name in ['ppa.csv']+[f'synthesis_evidence/{v}/{k}.rpt' for v in ('A0','K4','B1G8') for k in ('qor','area','timing')]:
        dst=run/'prior_evidence'/name;dst.parent.mkdir(parents=True,exist_ok=True);dst.write_bytes(z.read(name))
    (run/'round2_provenance.json').write_text(json.dumps(dict(status='PASS',round2_head=manifest['head'],round2_product_ref=manifest['product_ref'],artifact_hashes=len(manifest['artifact_sha256']),source_hashes=len(manifest['source_hashes']),zip_sha256=sha(r2),round2_tool_versions=manifest['tools']),indent=2))
protected={}
for name in git('ls-files','-z','rtl','verification','configs','filelists','fpga','models','asic','release').decode().split('\0'):
    if not name:continue
    p=root/name;protected[name]={'symlink':str(p.readlink())} if p.is_symlink() else sha(p)
(run/'protected_before.json').write_text(json.dumps(protected,indent=2));(run/'backup_sha256.json').write_text(json.dumps({str(p.relative_to(backup)):sha(p) for p in backup.rglob('*') if p.is_file()},indent=2))
