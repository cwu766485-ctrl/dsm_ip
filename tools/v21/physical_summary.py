"""Index the actual completed physical stages and unresolved closure checks."""
import csv
import json
import re
from pathlib import Path
from run import digest
from power_window_audit import vectors


def number(path,pattern):
    if not path.is_file():return None
    m=re.search(pattern,path.read_text(errors='replace'),re.M)
    return float(m[1]) if m else None


def summarize(out):
    rows=[]
    folders=list((out/'physical_smoke').glob('G8_single_attempt*'))+list((out/'physical').glob('*/*/[FU]'))+list((out/'physical').glob('*/*/*_signal_repair1'))
    folders+=list((out/'failed_attempts').glob('physical_*/*/[FU]'))+list((out/'failed_attempts').glob('host_restart*/*/[FU]'))
    for folder in sorted(folders):
        log=folder/'icc2.log'
        if not log.is_file():continue
        stages=re.findall(r'^V21_APR_(\w+)_COMPLETE$',log.read_text(errors='replace'),re.M)
        continuation=folder/'icc2_resume.log'
        if continuation.is_file():
            for stage in re.findall(r'^V21_APR_(\w+)_COMPLETE$',continuation.read_text(errors='replace'),re.M):
                if stage not in stages:stages.append(stage)
        intermediate=list(dict.fromkeys(re.findall(r'^V21_APR_CHECKPOINT_(\w+)$',log.read_text(errors='replace')+(continuation.read_text(errors='replace') if continuation.is_file() else ''),re.M)))
        retry=folder/'export_retry.log'
        if retry.is_file() and 'V21_APR_ROUTE_COMPLETE' in retry.read_text(errors='replace') and 'ROUTE' not in stages:stages.append('ROUTE')
        pg=folder/'route_pg_drc.rpt';connect=folder/'route_pg_connectivity.rpt';route=folder/'route_check.rpt'
        pg_errors=number(pg,r'Total number of errors found:\s*(\d+)')
        if pg.is_file() and 'No errors found.' in pg.read_text():pg_errors=0
        floating=None
        if connect.is_file():floating=sum(int(x) for x in re.findall(r'Number of floating std cells:\s*(\d+)',connect.read_text()))
        post_reports=list((folder/'postroute_pt').glob('*/pt.log'))
        project_reports=[p for p in (folder/'postroute_project_pt').glob('*/pt.log') if re.search(r'^V21_POSTROUTE_PT_COMPLETE$',p.read_text(errors='replace'),re.M)]
        project_setups=[number(p.parent/'summary.txt',r'^setup=([-\d.eE+]+)') for p in project_reports]
        project_holds=[number(p.parent/'summary.txt',r'^hold=([-\d.eE+]+)') for p in project_reports]
        project_violations=sum(sum('(VIOLATED' in line for line in (p.parent/'constraints.rpt').read_text().splitlines()) for p in project_reports if (p.parent/'constraints.rpt').is_file())
        diagnostic=folder/'diagnostics/pt25/pt.log'
        if diagnostic.is_file():post_reports.append(diagnostic)
        post_complete=[p for p in post_reports if 'V21_POSTROUTE_PT_COMPLETE' in p.read_text(errors='replace')]
        setups=[];holds=[];violations=0
        for p in post_complete:
            setup=number(p.parent/'summary.txt',r'^setup=([-\d.eE+]+)');hold=number(p.parent/'summary.txt',r'^hold=([-\d.eE+]+)')
            if setup is not None:setups.append(setup)
            if hold is None:hold=number(p.parent/'hold.rpt',r'slack \(VIOLATED\)\s+([-\d.eE+]+)')
            if hold is not None:holds.append(hold)
            if (p.parent/'constraints.rpt').is_file():violations+=sum('(VIOLATED' in l for l in (p.parent/'constraints.rpt').read_text().splitlines())
        fm=any(p.is_file() and re.search(r'^V21_POSTROUTE_FM_PASS$',p.read_text(errors='replace'),re.M) for p in (folder/'postroute_fm/fm.log',folder/'postroute_fm_retry_low/fm.log'))
        clean_retry=folder/'postroute_fm_retry_resume_only/fm.log'
        clean_retry_status='PASS' if clean_retry.is_file() and re.search(r'^V21_POSTROUTE_FM_PASS$',clean_retry.read_text(errors='replace'),re.M) and not re.search(r'^Error:',clean_retry.read_text(errors='replace'),re.M) else 'NA' if not clean_retry.is_file() else 'OPEN'
        netlist_audit=folder/'routed_netlist_audit.json'
        source=folder/'source_manifest.json'
        stage_checks={}
        for stage, prefix in (('floorplan',''),('placement','place_'),('cts','cts_'),('route','route_')):
            report=folder/(prefix+'pg_drc.rpt')
            count=number(report,r'Total number of errors found:\s*(\d+)')
            if report.is_file() and 'No errors found.' in report.read_text():count=0
            stage_checks[stage+'_pg_drc']=count
            report=folder/(prefix+'pg_connectivity.rpt')
            floating_counts=re.findall(r'Number of floating (?:wires|vias|std cells|hard macros|I/O pads|terminals|hierarchical blocks):\s*(\d+)',report.read_text()) if report.is_file() else []
            stage_checks[stage+'_pg_floating']=sum(map(int,floating_counts)) if floating_counts else None
        core=number(folder/'floorplan.rpt',r'Core Area is\s*:\s*([\d.]+)')
        routed_area=number(folder/'route_qor.rpt',r'^Cell Area \(netlist\):\s*([\d.]+)')
        clock=folder/'clock.rpt';clock_rows=[]
        if clock.is_file():
            clock_rows=re.findall(r'^All Clocks\s+\d+\s+\d+\s+\d+\s+[\d.]+\s+[\d.]+\s+([\d.]+)\s+([\d.]+)\s+\d+\s+\d+\s+[\d.]+',clock.read_text(),re.M)
        power={}
        physical_source=json.loads(source.read_text()) if source.is_file() else {}
        resume_manifest=folder/'resume_manifest.json'
        execution_profile=physical_source.get('execution_profile','ORIGINAL_FULL_COMMANDS')
        if resume_manifest.is_file():execution_profile='NATIVE_CHECKPOINTED_STAGES' if json.loads(resume_manifest.read_text()).get('checkpointed') else 'VERIFIED_RESTART_CONTINUATION'
        build=folder/'activity/build.json'
        annotation=folder/'activity/sdfAnnotateInfo'
        activity_provenance={}
        if build.is_file() and annotation.is_file():
            command=json.loads(build.read_text())['command']
            sdf=folder/'postroute_pt/tt0p9v25c/postroute.sdf'
            spefs=list(folder.glob('postroute_tt0p9v25c.*.spef'))
            if sdf.is_file() and len(spefs)==1 and any(arg.endswith(str(sdf.resolve())) for arg in command):
                activity_provenance=dict(sdf_sha256=digest(sdf),spef_sha256=digest(spefs[0]),sdc_sha256=digest(folder/'postroute.sdc'),annotation_sha256=digest(annotation),activity_mode='SDF_MAX_TT_ROUTED')
                for key,pattern in (('sdf_iopath',r'^#\s+IOPATH\s*=\s*(\d+)'),('sdf_interconnect',r'^#\s+INTERCONNECT\s*=\s*(\d+)'),('annotated_iopath',r'^#\s+IOPATH Delays\s*=\s*(\d+)'),('annotated_mipd',r'^#\s+INTERCONNECT\(MIPD\)\s*=\s*(\d+)'),('annotated_msid',r'^#\s+INTERCONNECT\(MSID\)\s*=\s*(\d+)')):
                    activity_provenance[key]=number(annotation,pattern)
                activity_provenance['supplied_entries_match']=(activity_provenance['sdf_iopath']==activity_provenance['annotated_iopath'] and activity_provenance['sdf_interconnect']==sum(activity_provenance[k] or 0 for k in ('annotated_mipd','annotated_msid')))
        for window in (folder/'power').glob('*/window.json'):
            log=window.parent/'pt.log'
            if not log.is_file() or not re.search(r'^THERMO5_V16_POWER_COMPLETE',log.read_text(),re.M):continue
            watts=number(window.parent/'power_summary.rpt',r'^Total Power\s*=\s*([\d.eE+-]+)')
            if watts is None:continue
            w=json.loads(window.read_text());n=w['payload_words'];scene=window.parent.name
            measured={'mW':1000*watts,'pJ_position':1000*watts*(w['duration_fs']/1e6)/(64*n) if n else None,'payload_words':n,'duration_fs':w['duration_fs']}
            if physical_source:
                scope=physical_source['scope'];variant=physical_source['implementation']
                pre=out/'power'/scope/variant/scene/'window.json'
                if pre.is_file():
                    baseline=json.loads(pre.read_text())
                    measured['matched_prelayout_window']=(baseline['duration_fs']==w['duration_fs'] and baseline['payload_words']==n and vectors(out,scope,variant,scene,baseline)==vectors(out,scope,variant,scene,w))
            measured['annotated_net_pct']=number(log,r'Number of annotated nets =\s*\d+\s*\(([\d.]+)%\)')
            for group in ('clock_network','register','combinational'):
                group_watts=number(window.parent/'power_summary.rpt',rf'^{group}\s+[\deE.+-]+\s+[\deE.+-]+\s+[\deE.+-]+\s+([\deE.+-]+)')
                if group_watts is not None:measured[group+'_mW']=1000*group_watts
            ramp=window.parent/'ramp_affected_activity.rpt'
            if ramp.is_file():
                pins=[(name,float(rate),source) for name,rate,source in re.findall(r'^"([^"]+)"\s+([\deE.+-]+)\s+(\w+)',ramp.read_text(),re.M)]
                measured['ramp_resolved_pins']=len(pins)
                measured['ramp_nonzero_toggle_pins']=[name for name,rate,_ in pins if rate>0]
                affected=number(window.parent/'ramp_affected_cell_power.rpt',r'^Totals \(\d+ cells\)\s+[\deE.+-]+\s+[\deE.+-]+\s+[\deE.+-]+\s+([\deE.+-]+)')
                if affected is not None:measured['ramp_affected_cell_total_mW']=1000*affected
            power[scene]=measured
        level=('L3' if 'ROUTE' in stages and len(post_complete)==5 and len(power)==5 else 'L3_PARTIAL' if 'ROUTE' in stages and len(post_complete)==5 and power else 'L2' if 'PLACE' in stages or 'CTS' in stages else 'L1')
        closure='OPEN'
        if level=='L3_PARTIAL':closure='NOT_CLOSED'
        if level=='L3':
            all_timing_good=(len(setups)==len(holds)==5 and min(setups)>=0 and min(holds)>=0 and violations==0)
            physical_good=(pg_errors==0 and floating==0 and number(route,r'Total number of open nets =\s*(\d+)')==0 and number(route,r'Total number of DRCs =\s*(\d+)')==0)
            closure='DIAGNOSTIC_ONLY' if all_timing_good and physical_good and fm and all(p.get('matched_prelayout_window') for p in power.values()) else 'NOT_CLOSED'
        rows.append(dict(**stage_checks,evidence_level=level,closure=closure,execution_profile=execution_profile,intermediate_checkpoints=' '.join(intermediate),path=str(folder.relative_to(out)),stages=' '.join(stages),core_area_um2=core,chip_area_um2=number(folder/'floorplan.rpt',r'Chip Area is\s*:\s*([\d.]+)'),placed_cell_area_um2=number(folder/'place_qor.rpt',r'^Cell Area \(netlist\):\s*([\d.]+)'),cts_cell_area_um2=number(folder/'cts_qor.rpt',r'^Cell Area \(netlist\):\s*([\d.]+)'),routed_cell_area_um2=routed_area,routed_cell_area_including_physical_um2=number(folder/'route_qor.rpt',r'^Cell Area \(netlist and physical only\):\s*([\d.]+)'),routed_utilization_pct=100*routed_area/core if routed_area is not None and core else None,route_wire_um=number(route,r'Total Routed Wire Length =\s*([\d.]+)'),route_buffer_area_um2=number(folder/'route_qor.rpt',r'^Total Buffer Area:\s*([\d.]+)'),max_cts_latency_ns=max((float(x[0]) for x in clock_rows),default=None),max_cts_skew_ns=max((float(x[1]) for x in clock_rows),default=None),placement_overflow=number(folder/'place_congestion.rpt',r'^Both Dirs\s*\|\s*(\d+)'),signal_open_nets=number(route,r'Total number of open nets =\s*(\d+)'),signal_drc=number(route,r'Total number of DRCs =\s*(\d+)'),pg_drc=pg_errors,floating_std_cells=floating,postroute_corners=len(post_complete),worst_setup_ns=min(setups,default=None),worst_hold_ns=min(holds,default=None),pt_violations=violations,project_postroute_corners=len(project_reports),project_worst_setup_ns=min((x for x in project_setups if x is not None),default=None),project_worst_hold_ns=min((x for x in project_holds if x is not None),default=None),project_pt_violations=project_violations if project_reports else None,gate_lec='PASS' if fm else 'OPEN',gate_lec_clean_resume_retry=clean_retry_status,routed_netlist_audit=json.loads(netlist_audit.read_text())['status'] if netlist_audit.is_file() else 'NA',activity_scenes=len(power),activity=json.dumps(power),activity_provenance=json.dumps(activity_provenance),source_manifest=str(source.relative_to(out)) if source.is_file() else 'Diagnostic mapped single G8'))
    for alias in sorted((out/'physical').glob('*/*/U/same_run_alias.json')):
        reference=alias.parent.parent/'F';metadata=json.loads(alias.read_text())
        if digest(reference/'source_manifest.json')!=metadata['source_manifest_sha256'] or digest(reference/'physical_products.json')!=metadata['physical_products_sha256']:continue
        original=next((row for row in rows if row['path']==str(reference.relative_to(out))),None)
        if original is not None:
            reused=dict(original,path=str(alias.parent.relative_to(out)),measurement_origin='IDENTICAL_A0_F_BASELINE',source_manifest=str(alias.relative_to(out)))
            rows.append(reused)
    return rows
