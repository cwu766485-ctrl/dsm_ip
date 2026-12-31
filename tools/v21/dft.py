"""Run the existing EF1 48-chain scan experiment on the current native mapped top."""
import json
import os
import sys
from pathlib import Path
from run import ROOT, digest, execute
from physical import selected_mapping
sys.path.insert(0,str(ROOT/'asic/dft'))
from verify_scan import scan_chains, dc_evidence, tester_protocol


def main(out,variant):
    if variant not in ('A0','G8'):raise ValueError('The V2.1 scan experiment is paired A0/G8')
    mapped,implementation=selected_mapping(out,'top',variant)
    d=out/'dft'/variant;d.mkdir(parents=True)
    top=(mapped/'top.txt').read_text().strip();lib=next(Path('/home/ray/pdk/TSMC28/standard_cell_rvt').rglob('tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db')).parent
    db=lib/'tcbn28hpcplusbwp7t40p140ssg0p81vm40c.db';min_db=lib/'tcbn28hpcplusbwp7t40p140ffg0p99vm40c.db'
    source=ROOT/'asic/dft/insert_scan.tcl';script=d/'insert_scan.tcl'
    script.write_text(source.read_text().replace('set top thermo5_asic_tx_top','set top $::env(DSM_DFT_TOP)'))
    (d/'input_manifest.json').write_text(json.dumps(dict(variant=variant,implementation=implementation,top=top,ddc_sha256=digest(mapped/'netlist/design.ddc'),reference_sha256=digest(mapped/'netlist/design.v'),original_script_sha256=digest(source),script_sha256=digest(script),chains=48,library_sha256={db.name:digest(db),min_db.name:digest(min_db)}),indent=2))
    os.environ.update(DSM_DFT_TOP=top,DSM_DFT_DB=str(db),DSM_DFT_MIN_DB=str(min_db),DSM_DFT_DDC=str(mapped/'netlist/design.ddc'),DSM_DFT_CHAINS='48')
    execute(['dc_shell','-f',script],d,d/'dc.log')
    if 'THERMO5_SCAN_EXPORT_COMPLETE' not in (d/'dc.log').read_text():raise RuntimeError('No current scan export marker')
    chains=scan_chains(d/'scan.spf');evidence=dc_evidence(d,chains)
    protocol=d/'scan_tester.spf';tester_protocol(d/'scan.spf',protocol)
    evidence['chains']=chains;evidence['requested_chains']=48
    evidence['acceptance_met']=len(chains)==48 and evidence['post_dft_violations']==0 and evidence['dc_spf_chain_inventory_matches'] and evidence['icg_count']>0 and evidence['icg_te_source_mismatches']==0
    (d/'scan_audit.json').write_text(json.dumps(evidence,indent=2))
    controls='test_se test_reset_disable scan_enable'
    if '"test_mode" In;' in protocol.read_text():controls+=' test_mode'
    os.environ.update(DSM_DFT_FUNCTIONAL_TEST_INPUTS=controls,DSM_DFT_REFERENCE=str(mapped/'netlist/design.v'),DSM_DFT_SCAN_NETLIST=str(d/'scan.v'),DSM_DFT_SCAN_SVF=str(d/'scan.svf'),DSM_DFT_SCAN_SPF=str(protocol),DSM_DFT_FUNCTIONAL_SDC=str(mapped/'netlist/design.sdc'),DSM_DFT_SCAN_OUTPUTS=' '.join(c['ScanOut'] for c in chains),DSM_DFT_CHAIN_IO=' '.join(c[k] for c in chains for k in ('ScanIn','ScanOut','ScanMasterClock')))
    fm=d/'lec';fm.mkdir();script=fm/'functional_lec.tcl';script.write_text((ROOT/'asic/dft/functional_lec.tcl').read_text().replace('set top thermo5_asic_tx_top','set top $::env(DSM_DFT_TOP)'))
    execute(['fm_shell','-f',script],fm,fm/'fm.log')
    if 'THERMO5_DFT_FUNCTIONAL_LEC_PASS' not in (fm/'fm.log').read_text():raise RuntimeError('Post-DFT functional LEC did not pass')
    if not evidence['acceptance_met']:raise RuntimeError('Scan audit incomplete or failing')


if __name__=='__main__':main(Path(sys.argv[1]).resolve(),sys.argv[2])
