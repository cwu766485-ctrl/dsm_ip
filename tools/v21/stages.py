"""Stage dispatch for isolated native builds. Errors are reflected in the caller's exit status."""
import os
import sys
import subprocess
from pathlib import Path
from run import ROOT, VARIANTS, execute, digest

def dispatch(args,out):
    stage=args.phase;v=args.variant
    if stage=='preflight':
        from preflight import prepare
        prepare(out,args.source_root)
    elif stage=='miter':
        import tempfile
        folder=out/'miter';folder.mkdir(exist_ok=True);d=Path(tempfile.mkdtemp(prefix='attempt.',dir=folder))
        execute(['vcs','-full64','-sverilog','+define+THERMO5_V21_ALLOW_P2','-f','filelists/ef1_backend.f','verification/v21/ef1_miter.sv','-top','ef1_miter',f'-Mdir={d}/csrc','-o',d/'simv'],ROOT,d/'build.log')
        for seed in range(2101,2109):
            log=d/f'seed{seed}.log';execute([d/'simv',f'+SEED={seed}'],d,log)
            if 'V21_MITER_PASS' not in log.read_text():raise RuntimeError(log)
    elif stage=='mutation':
        from mutations import main
        main(out/'mutations')
    elif stage in ('audit','coverage','lint','compatibility'):
        script='audit_uvm' if stage=='audit' else stage
        execute([sys.executable,ROOT/f'tools/v21/{script}.py',out],ROOT,out/f'{stage}_driver.log')
    elif stage=='feedback':
        d=out/'formal_feedback'/f'impl{VARIANTS[v]}';d.mkdir(parents=True)
        os.environ.update(V21_ROOT=str(ROOT),V21_FORMAL_OUT=str(d),V21_IMPL=str(VARIANTS[v]),VC_STATIC_HOME='/opt/Synopsys/vc_formal/V-2023.12-SP2')
        execute(['vc_static_shell','-f',ROOT/'asic/v21/feedback.tcl'],d,d/'formal.log')
        if 'V21_FORMAL_COMPLETE' not in (d/'formal.log').read_text():raise RuntimeError(d)
    elif stage=='formal':
        if v=='A0':raise ValueError('Use G8, K4 or P2 for the A0-to-candidate SEC')
        d=out/'formal'/f'impl{VARIANTS[v]}';d.mkdir(parents=True)
        os.environ.update(V21_ROOT=str(ROOT),V21_FORMAL_OUT=str(d),V21_IMPL=str(VARIANTS[v]),VC_STATIC_HOME="/opt/Synopsys/vc_formal/V-2023.12-SP2")
        execute(['vc_static_shell','-f',ROOT/'asic/v21/sec.tcl'],d,d/'formal.log')
        if 'V21_FORMAL_COMPLETE' not in (d/'formal.log').read_text():raise RuntimeError(d)
    elif stage in ('comm','rf'):
        execute([sys.executable,ROOT/f'tools/v21/{stage}.py',out,v],ROOT,out/f'{stage}_{v}.log')
    elif stage in ('synth','sta','sta_project','lec'):
        execute([sys.executable,ROOT/'asic/v21/flow.py',stage,out,args.scope,v],ROOT,out/f'{stage}_{args.scope}_{v}.log')
    elif stage in ('gls','power'):
        execute([sys.executable,ROOT/'asic/v21'/f'{stage}.py',out,args.scope,v],ROOT,out/f'{stage}_{args.scope}_{v}.log')
    elif stage=='physical':
        from physical import main
        main(out,v,args.scope)
    elif stage in ('report','pack'):
        from report import build
        build(out,pack=stage=='pack')
    elif stage=='all':
        from campaign import main
        main(out,args.source_root,args.resume)
    else:raise ValueError(stage)
