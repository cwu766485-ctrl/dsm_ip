"""Native URG populations, one per variant and interface mode; no exclusions."""
import json,sys
from pathlib import Path
from run import ROOT,execute

def main(out):
    items=json.loads((out/'coverage_inputs.json').read_text())
    for item in items:
        p=out/'coverage'/item['variant']/str(item['axil']);p.mkdir(parents=True)
        paths=[ROOT/item['build'],*[ROOT/x for x in item['case_dbs']]]
        execute(['urg','-full64','-dir',*paths,'-report',p/'raw','-format','both'],ROOT,p/'urg.log')
        print(item['variant'],item['axil'],'coverage merge complete',flush=True)
if __name__=='__main__':main(Path(sys.argv[1]).resolve())
