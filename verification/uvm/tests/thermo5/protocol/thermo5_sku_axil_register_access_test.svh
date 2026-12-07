// AXI-Lite register/protocol verification without starting the thermo5 stream.
// End-to-end commit application and four-plane bit-true behavior are checked
// separately by thermo5_sku_axil_config_test and its image variants.
class thermo5_sku_axil_register_access_test extends thermo5_sku_axil_base_test;
  `uvm_component_utils(thermo5_sku_axil_register_access_test)

  thermo5_axil_regmodel register_image;
  thermo5_axil_reg_adapter register_adapter;
  thermo5_axil_success_predictor image_predictor;

  function new(string name, uvm_component parent);
    super.new(name,parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    register_image=thermo5_axil_regmodel::type_id::create("register_image");
    register_image.build();
    register_adapter=thermo5_axil_reg_adapter::type_id::create("register_adapter");
    image_predictor=thermo5_axil_success_predictor::type_id::create("image_predictor",this);
  endfunction

  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    register_image.default_map.set_sequencer(env.axil.sequencer,register_adapter);
    register_image.default_map.set_auto_predict(0);
    image_predictor.map=register_image.default_map;
    image_predictor.adapter=register_adapter;
    env.axil.monitor.ap.connect(image_predictor.bus_in);
  endfunction

  task automatic check_image_register(uvm_reg image_reg);
    uvm_status_e status;
    image_reg.mirror(status,UVM_CHECK,UVM_FRONTDOOR);
    if (status!=UVM_IS_OK)
      `uvm_fatal("AXIL_RAL_READ",$sformatf("Frontdoor mirror read failed for %s",image_reg.get_name()))
  endtask

  task run_phase(uvm_phase phase);
    uvm_status_e status;
    bit [1:0] response;
    phase.raise_objection(this);
    wait(vif.src_rst_n && vif.core_rst_n);
    wait_axil_reset_release();
    register_image.reset();
    check_image_register(register_image.control_reg);
    check_image_register(register_image.status_reg);
    check_image_register(register_image.id_reg);
    check_image_register(register_image.taps_reg);
    foreach (register_image.coefficient[index])
      check_image_register(register_image.coefficient[index]);

    register_image.coefficient[0].write(status,32'h1122_3344,UVM_FRONTDOOR);
    if (status!=UVM_IS_OK || register_image.coefficient[0].get_mirrored_value()!=32'h1122_3344)
      `uvm_fatal("AXIL_RAL_WRITE","Coefficient write did not reach the explicit predictor")
    axil_write(8'h10,32'h0000_aa00,0,0,response,4'b0010);
    if (response!=0 || register_image.coefficient[0].get_mirrored_value()!=32'h1122_aa44)
      `uvm_fatal("AXIL_RAL_WSTRB","Explicit prediction did not preserve unstrobed bytes")
    check_image_register(register_image.coefficient[0]);
    register_image.coefficient[0].write(status,32'h4000,UVM_FRONTDOOR);
    if (status!=UVM_IS_OK) `uvm_fatal("AXIL_RAL_RESTORE","Could not restore C1 reset image")
    check_image_register(register_image.coefficient[0]);

    run_register_access_checks();
    `uvm_info("SKU_PASS",
      "THERMO5_AXIL_REGISTER_ACCESS_UVM_PASS: ID/STATUS/TAPS/coefficient map, AW/W skew, WSTRB, DECERR, response backpressure and RAL image mirror checked without stream traffic",
      UVM_NONE)
    phase.drop_objection(this);
  endtask
endclass
