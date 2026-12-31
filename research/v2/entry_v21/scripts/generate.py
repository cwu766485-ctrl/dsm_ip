from pathlib import Path
import sys,hashlib,json,re
ROOT=Path(__file__).resolve().parents[4]; SRC=ROOT/'research/v2/entry_v21';R2=ROOT/'research/v2/round2'
WRAP=ROOT/'rtl/datapath/ti_duc/tid32_thermo5_fs4_multipa_tx.sv';TB=ROOT/'verification/uvm/tb/thermo5_sku_uvm_tb.sv'; CORE=R2/'sim/v20_prefix_core.sv'; PROBE=R2/'rtl_probe/dsm_v20_probe.sv'
PARAM={'A0':None,'G8':(2,8),'K4':(4,0),'G4':(2,4),'K8':(8,0)}
def gen(run,v):
 d=run/'bindings'/v;d.mkdir(parents=True,exist_ok=False);w=WRAP.read_text();t=TB.read_text();p=PROBE.read_text()
 if v!='A0':
  k,g=PARAM[v];needle='tid32_cartesian_fs4_gt_tx #(.W(W), .CHANNELS(CHANNELS)) u_tid (';assert w.count(needle)==1;w=w.replace(needle,f'v20_prefix_core #(.K({k}), .G({g})) u_tid (')
  start=t.index('        wire [31:0] vi_zero;',t.index('g_selected_ef1_state'));end=t.index('\n      end\n    end\n  endgenerate',start);path='dut.u_frontend.g_tidsm_product.u_tid.g_branch[b].g_order1.u_tid';t=t[:start]+f'''        wire [31:0] vi_zero,vq_zero;
        for (genvar lane=0;lane<32;lane++) begin:g_lane
          assign vi_zero[lane]=({path}.v[0][lane] == '0);
          assign vq_zero[lane]=({path}.v[1][lane] == '0);
        end
        assign bus.tidsm_state_zero[b]=(&vi_zero)&&(&vq_zero)&&({path}.residual[0]=='0)&&({path}.residual[1]=='0)&&!{path}.bank;'''+t[end:]
  p=re.sub(r'^bind tid32_cartesian_fs4_gt_tx .*?;\n','',p,flags=re.M);p+='\n'+(SRC/'sim/candidate_probe.sv').read_text()
  p+='\n'+WRAP.read_text().replace('module tid32_thermo5_fs4_multipa_tx #(','module v21_a0_reference #(')+'\n'+(SRC/'sim/shadow.sv').read_text()
 (d/'wrapper.sv').write_text(w);(d/'uvm_tb.sv').write_text(t);(d/'probe.sv').write_text(p)
 fl=(ROOT/'verification/uvm/sim/thermo5_sku_filelist.f').read_text();fl=fl.replace(str(WRAP.relative_to(ROOT)),str(d/'wrapper.sv')).replace(str(TB.relative_to(ROOT)),str(d/'uvm_tb.sv'));(d/'uvm.f').write_text(fl)
 def expand(f):
  arr=[]
  for l in f.read_text().splitlines():
   l=l.strip()
   if l.startswith('-f '):arr+=expand(ROOT/l.split()[1])
   elif l and not l.startswith('#'):arr.append(l)
  return arr
 fs=expand(ROOT/'filelists/ef1_asic.f');fs=[str(d/'wrapper.sv') if x==str(WRAP.relative_to(ROOT)) else x for x in fs]
 if v!='A0':fs.append(str(CORE))
 (d/'asic.f').write_text('\n'.join(fs)+'\n');(d/'binding.json').write_text(json.dumps({'variant':v,'params':PARAM[v],'source_wrapper_sha':hashlib.sha256(WRAP.read_bytes()).hexdigest(),'generated_wrapper_sha':hashlib.sha256(w.encode()).hexdigest(),'uvm_tb_sha':hashlib.sha256(t.encode()).hexdigest(),'probe_sha':hashlib.sha256(p.encode()).hexdigest()},indent=2))
if __name__=='__main__':
 for v in PARAM:gen(Path(sys.argv[1]),v)
