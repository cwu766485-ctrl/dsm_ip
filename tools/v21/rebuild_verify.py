"""Verify a feedback source patch and all files in a disposable clean archive."""
import csv,hashlib,io,json,os,shutil,subprocess,sys,tempfile,zipfile
from pathlib import Path
from run import ROOT,digest
BASE='e470bad01000c4dbb4340f4fbad98820c42a692e'

def main(zip_path):
    tree=Path(tempfile.mkdtemp(prefix='dsm_v21_verified_rebuild_',dir=ROOT.parent));archive=tree/'base.tar'
    with archive.open('wb') as f:subprocess.run(['git','-C',str(ROOT),'archive',BASE],stdout=f,check=True)
    subprocess.run(['tar','-xf',archive,'-C',tree],check=True)
    env=dict(os.environ,GIT_CEILING_DIRECTORIES=str(tree.parent));patch=tree/'feedback.patch';rows=[]
    with zipfile.ZipFile(zip_path) as z:
        patch.write_bytes(z.read('changes/tracked.patch'))
        subprocess.run(['git','apply','--check','--ignore-space-change',str(patch)],cwd=tree,env=env,check=True)
        subprocess.run(['git','apply','--ignore-space-change',str(patch)],cwd=tree,env=env,check=True)
        for n in z.namelist():
            if n.startswith('changes/new/'):
                rel=Path(n).relative_to('changes/new');p=tree/rel;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(z.read(n))
        for kind in ('new','tracked'):
            for row in csv.DictReader(io.StringIO(z.read(f'changes/{kind}_files.csv').decode())):
                p=tree/row['path']
                if digest(p)!=row['sha256']:
                    # Git archive and a text patch may choose different line endings.
                    data=p.read_bytes();crlf=data.replace(b'\r\n',b'\n').replace(b'\n',b'\r\n')
                    if hashlib.sha256(crlf).hexdigest()==row['sha256']:p.write_bytes(crlf)
                    elif hashlib.sha256(data.replace(b'\r\n',b'\n')).hexdigest()==row['sha256']:p.write_bytes(data.replace(b'\r\n',b'\n'))
                if digest(p)!=row['sha256']:raise RuntimeError(f'reconstruction mismatch {p}')
                rows.append(row)
    print(json.dumps({'source_tree':str(tree),'verified_files':len(rows),'status':'PASS'}))
if __name__=='__main__':main(Path(sys.argv[1]).resolve())
