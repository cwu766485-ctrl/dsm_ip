// Value-only snapshots keep expected pa_ready masks independent of driver state.
typedef struct packed {
  logic [3:0] expected_ready;
  bit         is_manual;
} thermo5_pa_ready_plan_t;

typedef struct packed {
  bit         reset_n;
  logic [3:0] ready;
} thermo5_pa_ready_pins_t;

`uvm_analysis_imp_decl(_pa_ready_plan)
`uvm_analysis_imp_decl(_pa_ready_pins)

class thermo5_pa_ready_stimulus_checker extends uvm_component;
  `uvm_component_utils(thermo5_pa_ready_stimulus_checker)

  uvm_analysis_imp_pa_ready_plan#(thermo5_pa_ready_plan_t, thermo5_pa_ready_stimulus_checker) plan_imp;
  uvm_analysis_imp_pa_ready_pins#(thermo5_pa_ready_pins_t, thermo5_pa_ready_stimulus_checker) pins_imp;

  int unsigned planned, matched, manual_matched, random_matched;
  local thermo5_pa_ready_plan_t pending[$];
  local bit started;

  function new(string name, uvm_component parent);
    super.new(name, parent);
    plan_imp = new("plan_imp", this);
    pins_imp = new("pins_imp", this);
  endfunction

  function void write_pa_ready_plan(thermo5_pa_ready_plan_t plan);
    if (pending.size() != 0) begin
      `uvm_error("PA_STIM_DROPPED",
        $sformatf("New pa_ready plan (%04b) arrived before prior plan (%04b) was sampled",
                  plan.expected_ready, pending[0].expected_ready))
      pending.delete();
    end
    pending.push_back(plan);
    planned++;
    started = 1'b1;
  endfunction

  function void write_pa_ready_pins(thermo5_pa_ready_pins_t pins);
    thermo5_pa_ready_plan_t plan;
    if (!started) return;
    if (pending.size() == 0) begin
      `uvm_error("PA_STIM_MISSING",
        $sformatf("pa_ready=%04b sampled at posedge without a driver plan", pins.ready))
      return;
    end
    plan = pending.pop_front();
    if ($isunknown(pins.ready)) begin
      `uvm_error("PA_STIM_UNKNOWN",
        $sformatf("pa_ready has unknown bits: expected=%04b observed=%b",
                  plan.expected_ready, pins.ready))
    end else if (pins.ready !== plan.expected_ready) begin
      `uvm_error("PA_STIM_MASK",
        $sformatf("pa_ready mismatch: expected=%04b observed=%04b",
                  plan.expected_ready, pins.ready))
    end else begin
      matched++;
      if (plan.is_manual)
        manual_matched++;
      else
        random_matched++;
    end
  endfunction

  function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    if (pending.size() > 1)
      `uvm_error("PA_STIM_PENDING",
        $sformatf("%0d pa_ready plans remain unsampled at end of test", pending.size()))
  endfunction
endclass
