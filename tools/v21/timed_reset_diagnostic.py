"""Correlate the actual G8 timed-directed checks with unchanged external reset events."""
import json
import sys
from pathlib import Path
from run import ROOT, execute, digest


def main(out):
    scope='top';variant='G8';g=out/'gls'/scope/variant;d=g/'timed_reset_diagnostic';d.mkdir()
    sdf=out/'pt'/scope/variant/'ssg0p81vm40c/delay.sdf';mapped=out/'synthesis'/scope/variant/'netlist/design.v'
    original=g/'tb.sv';tb=d/'tb.sv';source=original.read_text();pos=source.rfind('endmodule')
    monitor='''
  // Testbench observation only. The original stimulus and DUT are untouched.
  always @(s_axil_aresetn or s_axis_aresetn or core_aresetn or rf_link_ready or compare_payload or fault_test)
    $display("V21_TB_EVENT time=%0t reset=%b%b%b link=%b compare=%b fault=%b",$realtime,s_axil_aresetn,s_axis_aresetn,core_aresetn,rf_link_ready,compare_payload,fault_test);
  always @(dut.g_product_u_core.u_cfg.run_sync1_reg.D)
    $display("V21_CDC_INPUT time=%0t D=%b",$realtime,dut.g_product_u_core.u_cfg.run_sync1_reg.D);
'''
    tb.write_text(source[:pos]+monitor+source[pos:]);(d/'inputs.json').write_text(json.dumps(dict(original_tb_sha256=digest(original),observed_tb_sha256=digest(tb),netlist_sha256=digest(mapped),sdf_sha256=digest(sdf)),indent=2))
    cell=next(Path('/home/ray/pdk/TSMC28/standard_cell_rvt').rglob('tcbn28hpcplusbwp7t40p140.v'))
    name='tb_thermo5_asic_tx_top'
    execute(['vcs','-full64','-sverilog','+neg_tchk','-negdelay','+sdfverbose','-sdf',f'max:{name}.dut:{sdf}',cell,mapped,ROOT/'integration/rf_stub/thermo5_rf_serializer_model.sv',tb,'-top',name,f'-Mdir={d}/csrc','-o',d/'simv'],d,d/'compile.log')
    log=d/'directed.log';execute([d/'simv',f'+VECTORS={out}/rf/vectors/directed','+WORDS=112','+PACKETS=2'],d,log)
    events=[line for line in log.read_text().splitlines() if line.startswith(('V21_TB_EVENT','V21_CDC_INPUT'))]
    (d/'events.txt').write_text('\n'.join(events)+'\n')
    if 'THERMO5_ASIC_LINK_LOSS_PASS' not in log.read_text():raise RuntimeError('Directed functional check failed')


if __name__=='__main__':main(Path(sys.argv[1]).resolve())
