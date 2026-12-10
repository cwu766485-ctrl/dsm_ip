// Register ABI and COMMIT default checks; inherits the shared AXI-Lite base.

class thermo5_sku_axil_config_test extends thermo5_sku_axil_base_test;
  `uvm_component_utils(thermo5_sku_axil_config_test)
  function new(string name, uvm_component parent); super.new(name,parent); endfunction
endclass
