"""Normalize successful PT reports and write the Phase 0 evidence manifest."""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys
from extract import ROOT, sha, write_csv

NUM = r'[-+]?\d+(?:\.\d+)?(?:[eE][-+]?\d+)?'


def require_complete(folder):
    log=(folder/'pt.log').read_text()
    assert '\nPHASE0_QUERY_COMPLETE\n' in log, folder
    assert not re.search(r'^Error:',log,re.M), folder
    return log


def path_rows(sku,scope,path):
    text=path.read_text()
    blocks=re.split(r'(?=^  Startpoint:)',text,flags=re.M)[1:]
    assert len(blocks)==100,(path,len(blocks))
    rows=[]
    for rank,block in enumerate(blocks,1):
        def grab(label): return re.search(r'^  '+label+r':\s+(\S+)',block,re.M)[1]
        slack=float(re.search(r'^  slack\s+\(\w+\)\s+('+NUM+r')\s*$',block,re.M)[1])
        arrival=float(re.search(r'^  data arrival time\s+('+NUM+r')\s*$',block,re.M)[1])
        required=float(re.search(r'^  data required time\s+('+NUM+r')\s*$',block,re.M)[1])
        rows.append(dict(status='SYNTHESIZED',sku=sku,scope=scope,corner='ssg0p81vm40c',rank=rank,startpoint=grab('Startpoint'),endpoint=grab('Endpoint'),path_group=grab('Path Group'),slack_ns=slack,arrival_ns=arrival,required_ns=required,report=str(path.relative_to(ROOT))))
    assert all(a['slack_ns']<=b['slack_ns'] for a,b in zip(rows,rows[1:])), path
    return rows


def power_values(path,key):
    match=re.search(r'^'+key+r'\s+('+NUM+r')\s+('+NUM+r')\s+('+NUM+r')\s+('+NUM+r')',path.read_text(),re.M)
    assert match,path
    return [float(x)*1000 for x in match.groups()]


def main():
    p=argparse.ArgumentParser(); p.add_argument('--source-root',type=Path,required=True); p.add_argument('--run',type=Path,required=True); args=p.parse_args()
    source=args.source_root.resolve(); run=args.run.resolve(); out=ROOT/'research/baseline'
    area=list(csv.DictReader((out/'area_breakdown.csv').open())); power=[]; timings=[]
    manifest=json.loads((out/'mapped_inputs.json').read_text())
    manifest['baseline_commit']=subprocess.check_output(['git','rev-parse','7c787bbc'],cwd=ROOT,text=True).strip()
    manifest['mapping_stage']='28nm RVT post-clock-gating, pre-DFT mapped ASIC functional netlists; V1.10 LEC bound to frozen RTL; V1.11 frozen FPGA baseline is research source revision.'
    manifest['tools']={'Design Compiler':'V-2023.12-SP1 (historical synthesis)','PrimeTime/PrimePower':'V-2023.12-SP2','VCS':'V-2023.12-SP1_Full64','Python':sys.version.split()[0]}
    manifest['commands']={
        'area':'python3 research/baseline/extract.py --source-root "$PH0_SOURCE_ROOT" --lib "$PH0_LIB_DIR/tcbn28hpcplusbwp7t40p140ssg0p81vm40c.lib"',
        'timing':'research/baseline/run_pt.sh SKU timing runs/phase0/${SKU}_timing_scoped',
        'power':'research/baseline/run_pt.sh SKU power runs/phase0/${SKU}_power_mapped',
        'capture':'research/analysis/run_capture.sh runs/phase0/capture_final',
        'model':'python3 research/models/validate.py --capture runs/phase0/capture_final --output research/models/validation_results.json',
        'collect':'python3 research/baseline/collect_reports.py --source-root "$PH0_SOURCE_ROOT" --run runs/phase0',
    }
    manifest['evidence_status']={'area':'SYNTHESIZED','power':'SYNTHESIZED','timing':'SYNTHESIZED','clipping':'SIMULATED','models':'SIMULATED','candidate_complexity':'THEORETICAL','candidate_ppa':'BLOCKED','board_measurement':'BLOCKED','reference_script':'BLOCKED: dsm_v2_feasibility.py not available locally'}
    manifest['frozen_rtl_hash_check']={}
    v110=json.loads((ROOT/'docs/evidence/V110_EVIDENCE_MANIFEST.json').read_text())
    for name,digest in v110['frozen_inputs'].items():
        if name.startswith(('rtl/datapath/','rtl/core/','rtl/top/asic/','rtl/interface/','rtl/common/','rtl/control/','rtl/rf_interface/','asic/constraints/','configs/sku/','filelists/')):
            path=ROOT/name
            if path.is_file():
                actual=sha(path)
                # Later V1.11 changes may add files or move compatibility paths; record exact comparison.
                manifest['frozen_rtl_hash_check'][name]={'sha256':actual,'matches_v110':actual==digest}
    for sku in ('ef1','mash11'):
        t=run/f'{sku}_timing_scoped'; pwr=run/f'{sku}_power_mapped'
        require_complete(t); log=require_complete(pwr)
        for scope,name in [('chip','top100.rpt'),('DSM internal','dsm_top100.rpt')]:
            timings+=path_rows(sku,scope,t/name)
        hierarchy=(pwr/'power_hierarchy.rpt').read_text()
        def add_row(instance,module,vals,scope,report,annotation=''):
            power.append(dict(status='SYNTHESIZED',sku=sku,corner='tt0p9v25c',workload='active_256qam matched SAIF',scope=scope,instance=instance,module=module,internal_mw=round(vals[0],6),switching_mw=round(vals[1],6),leakage_mw=round(vals[2],6),total_mw=round(vals[3],6),report=str(report.relative_to(ROOT)),notes=annotation))
        summary=pwr/'power_summary.rpt'; summary_text=summary.read_text()
        values=[float(re.search(pattern+r'\s*=\s*('+NUM+r')',summary_text)[1])*1000 for pattern in ('Cell Internal Power','Net Switching Power','Cell Leakage Power','Total Power')]
        add_row('thermo5_asic_tx_top','thermo5_asic_tx_top',values,'chip',summary)
        for row in area:
            if row['sku']!=sku or row['module']=='thermo5_asic_tx_top': continue
            pattern=r'^\s*'+re.escape(row['instance'].split('/')[-1])+r'\s+\('+re.escape(row['module'])+r'\)\s+('+NUM+r')\s+('+NUM+r')\s+('+NUM+r')\s+('+NUM+r')'
            match=re.search(pattern,hierarchy,re.M); assert match,row
            add_row(row['instance'],row['module'],[float(v)*1000 for v in match.groups()],'module inclusive',pwr/'power_hierarchy.rpt')
        with_pin=power_values(pwr/'clock_network.rpt','clock_network'); without=power_values(pwr/'clock_network_without_register_pin.rpt','clock_network')
        add_row('thermo5_asic_tx_top','clock_network',with_pin,'clock network incl register clock pin',pwr/'clock_network.rpt')
        add_row('thermo5_asic_tx_top','clock_network',without,'clock network excl register clock pin',pwr/'clock_network_without_register_pin.rpt')
        pin=round(with_pin[0]-without[0],3)
        add_row('thermo5_asic_tx_top','register clock pin internal', [pin,0,0,pin],'clock pin internal difference',pwr/'clock_network.rpt','Difference between internal power with and without register clock-pin inclusion (no output toggle); rounded report values; chip scope')
        entry=manifest['inputs'][sku]
        entry['dc_log']=f'runs/v16p1_cg/dc/{sku}/dc.log'
        entry['dc_log_sha256']=sha(source/entry['dc_log'])
        entry['historical_dc_script']='asic/synthesis/run_dc_v16p1_clock_gating.tcl'
        entry['historical_dc_compile']='compile_ultra -no_autoungroup -gate_clock; compile_ultra -incremental'
        entry['historical_power_summary_sha256']=sha(source/f'runs/v16p1_final_audit.6nQQVI/power/{sku}/cg_tt0p9v25c/power_summary.rpt')
        entry['annotated_nets']=re.search(r'Number of annotated nets = (\d+) \(([^)]+)\)',log).groups()
        entry['power_report_warnings']=len(re.findall(r'^Warning:',log,re.M))
        entry['historical_power_summary']=f'runs/v16p1_final_audit.6nQQVI/power/{sku}/cg_tt0p9v25c/power_summary.rpt'
        old=(source/entry['historical_power_summary']).read_text()
        assert abs(float(re.search(r'Total Power\s*=\s*('+NUM+r')',old)[1])*1000-values[3])<0.01
        entry['saif']=f'runs/v16p1_final_audit.6nQQVI/{sku}_active_256qam.saif'
        entry['saif_sha256']=sha(source/entry['saif'])
        entry['saif_map']=f'runs/v16p1_cg/fm/{sku}/reports/fm_primepower_saif_map.tcl'
        entry['saif_map_sha256']=sha(source/entry['saif_map'])
    write_csv(out/'power_breakdown.csv',power); write_csv(out/'timing_summary.csv',timings)
    manifest['run_reports']={str(path.relative_to(ROOT)):sha(path) for pattern in ['*timing_scoped/*.rpt','*timing_scoped/pt.log','*power_mapped/*.rpt','*power_mapped/pt.log','capture_final/*.csv','capture_final/*.log','capture_final_driver.log','extract_reconciled.log','validation_final_with_oracle.log'] for path in sorted(run.glob(pattern)) if path.is_file()}
    manifest['capture_configuration']={'seed':20261219,'sku':'EF1','W':16,'L':32,'STEP':7168,'frame_gain_q14':16384,'dpd':'one tap identity','words_per_profile':224,'complex_samples_per_profile':7168,'numpy_version':__import__('numpy').__version__}
    manifest['source_sdc_sha256']=sha(ROOT/'asic/constraints/thermo5_asic_tx_top.sdc')
    manifest['normalized_outputs']={str(path.relative_to(ROOT)):sha(path) for path in sorted((ROOT/'research').rglob('*')) if path.is_file() and path.suffix in ('.csv','.py','.sv','.sh','.tcl','.json','.md') and path.name!='baseline_manifest.json' and '__pycache__' not in path.parts}
    (out/'baseline_manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
    print(f'{len(power)} power rows, {len(timings)} timing paths; {len(manifest["run_reports"])} report hashes')

if __name__=='__main__': main()
