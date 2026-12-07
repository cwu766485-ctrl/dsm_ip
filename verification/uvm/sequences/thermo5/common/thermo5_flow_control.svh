// Observe the atomic PA word at the sampling edge selected by the caller.
task automatic thermo5_wait_pa_stall(virtual thermo5_sku_if vif,
                                    int cycles, bit sample_negedge,
                                    int ready_mask, output bit seen);
  seen=0;
  repeat (cycles) begin
    if (sample_negedge) @(negedge vif.core_clk);
    else @(posedge vif.core_clk);
    seen=(vif.pa_valid==4'hf &&
          (ready_mask<0 ? vif.pa_ready!=4'hf : vif.pa_ready==4'(ready_mask)));
    if (seen) break;
  end
endtask
