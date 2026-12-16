// Active PA sink driver. This component is the only procedural owner of
// pa_ready; tests request readiness through thermo5_pa_sink_agent::set_ready.
class thermo5_pa_sink_driver extends uvm_component;
  `uvm_component_utils(thermo5_pa_sink_driver)
  virtual thermo5_sku_if vif;
  thermo5_sku_config cfg;
  uvm_analysis_port#(thermo5_pa_ready_plan_t) ready_plan_ap;
  logic [3:0] requested_ready = 4'hf;

  function new(string name, uvm_component parent);
    super.new(name,parent);
    ready_plan_ap=new("ready_plan_ap",this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual thermo5_sku_if)::get(this,"","vif",vif) ||
        !uvm_config_db#(thermo5_sku_config)::get(this,"","cfg",cfg))
      `uvm_fatal("NOVIF","PA sink driver requires interface and SKU configuration")
  endfunction

  task set_requested_ready(input logic [3:0] ready);
    cfg.manual_pa_ready=1'b1;
    requested_ready=ready;
    do @(posedge vif.core_clk); while (vif.pa_ready !== ready);
  endtask

  virtual task drive_ready(input logic [3:0] ready);
    vif.pa_ready <= ready;
  endtask

  task run_phase(uvm_phase phase);
    logic [3:0] random_ready;
    logic [3:0] next_ready;
    thermo5_pa_ready_plan_t plan;
    vif.pa_ready=4'hf;
    forever begin
      @(negedge vif.core_clk);
      if (cfg.manual_pa_ready) begin
        next_ready = requested_ready;
      end else if (cfg.random_pa_ready &&
                   $urandom_range(0,99)<cfg.pa_stall_percent) begin
        if (cfg.random_partial_pa_ready) begin
          random_ready=$urandom_range(0,15);
          next_ready = (random_ready==4'hf) ? 4'h0 : random_ready;
        end else begin
          next_ready = 4'h0;
        end
      end else begin
        next_ready = 4'hf;
      end
      plan.expected_ready = next_ready;
      plan.is_manual = cfg.manual_pa_ready;
      ready_plan_ap.write(plan);
      drive_ready(next_ready);
    end
  endtask
endclass
