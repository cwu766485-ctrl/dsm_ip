// Value-only snapshots keep the expected stream independent of mutable driver items.
localparam int SI_AXIS=0, SI_AW=0, SI_W=1, SI_AR=2, SI_B=3, SI_R=4;

typedef struct packed {
  bit [4:0] channels;
  logic [4:0][465:0] payload;
  int unsigned delay_cycles;
} thermo5_stimulus_plan_t;

typedef struct packed {
  bit reset_n;
  logic [4:0] valid, ready;
  logic [4:0][465:0] payload;
} thermo5_stimulus_pins_t;

`uvm_analysis_imp_decl(_stim_plan)
`uvm_analysis_imp_decl(_stim_pins)
`uvm_analysis_imp_decl(_stim_done)

class thermo5_stimulus_checker extends uvm_component;
  `uvm_component_utils(thermo5_stimulus_checker)

  uvm_analysis_imp_stim_plan#(thermo5_stimulus_plan_t,thermo5_stimulus_checker) plan_imp;
  uvm_analysis_imp_stim_pins#(thermo5_stimulus_pins_t,thermo5_stimulus_checker) pins_imp;
  uvm_analysis_imp_stim_done#(bit,thermo5_stimulus_checker) done_imp;

  // AXIS preserves the current offered beat across reset. AXI-Lite cancels
  // the request, including any partially accepted address/data pair.
  bit abort_on_reset;
  int unsigned planned, matched, aborted, carried;
  typedef struct {
    thermo5_stimulus_plan_t plan;
    int unsigned ordinal;
    bit retired, crossed_reset;
    bit [4:0] accepted, offered, mismatched;
    realtime retire_time;
    longint unsigned age;
  } pending_request_t;

  local pending_request_t pending[$];
  local bit in_reset;
  local bit [4:0] held;

  function new(string name, uvm_component parent);
    super.new(name,parent);
    plan_imp=new("plan_imp",this);
    pins_imp=new("pins_imp",this);
    done_imp=new("done_imp",this);
  endfunction

  local function string channel_name(int channel);
    if (!abort_on_reset) return "AXIS";
    case (channel)
      SI_AW: return "AW";
      SI_W: return "W";
      SI_AR: return "AR";
      SI_B: return "B";
      SI_R: return "R";
      default: return "unknown";
    endcase
  endfunction

  local function void reconcile(bit finishing=0);
    while (pending.size()!=0 && pending[0].retired &&
           (finishing || pending[0].retire_time != $realtime)) begin
      pending_request_t entry=pending.pop_front();
      if (entry.accepted != entry.plan.channels)
        `uvm_error("STIM_MISSING",$sformatf("request %0d retired with missing pin handshakes: mask=%05b",
                                           entry.ordinal,entry.plan.channels & ~entry.accepted))
      else if (entry.mismatched == 0)
        matched++;
    end
  endfunction

  function void write_stim_plan(thermo5_stimulus_plan_t plan);
    pending_request_t entry;
    reconcile();
    entry.plan=plan;
    entry.ordinal=++planned;
    pending.push_back(entry);
  endfunction

  function void write_stim_done(bit done);
    foreach (pending[i]) begin
      if (!pending[i].retired) begin
        // Pin sampling and item_done may run in either active-region order.
        pending[i].retired=1;
        pending[i].retire_time=$realtime;
        return;
      end
    end
    if (!in_reset)
      `uvm_error("STIM_EXTRA","Driver retired a request without a live plan")
  endfunction

  local function void sample_channel(int channel, thermo5_stimulus_pins_t pins);
    if (held[channel] && pins.valid[channel] !== 1'b1)
      `uvm_error("STIM_STABILITY",
        $sformatf("%s VALID withdrawn before handshake",channel_name(channel)))
    held[channel]=0;
    if (pins.valid[channel] !== 1'b1) return;

    // AXI-Lite preserves order per channel independently. A new AR can
    // be offered while the preceding read still waits for its R handshake.
    foreach (pending[i]) begin
      if (!pending[i].plan.channels[channel] || pending[i].accepted[channel]) continue;
      if ((channel==SI_B || channel==SI_R) &&
          ((pending[i].plan.channels & 5'b00111) != (pending[i].accepted & 5'b00111)))
        `uvm_error("STIM_ORDER",$sformatf("%s response accepted before request %0d",
                                         channel_name(channel),pending[i].ordinal))
      if (!abort_on_reset && !pending[i].offered[channel] && !pending[i].crossed_reset &&
          pending[i].age < longint'(pending[i].plan.delay_cycles))
        `uvm_error("STIM_TIMING",$sformatf("AXIS request %0d launched after %0d of %0d requested idle cycles",
          pending[i].ordinal,pending[i].age,pending[i].plan.delay_cycles))
      pending[i].offered[channel]=1;
      if (!pending[i].mismatched[channel] &&
          pins.payload[channel] !== pending[i].plan.payload[channel]) begin
        pending[i].mismatched[channel]=1;
        `uvm_error("STIM_PAYLOAD",$sformatf("%s request %0d expected=%h observed=%h",
          channel_name(channel),pending[i].ordinal,pending[i].plan.payload[channel],pins.payload[channel]))
      end
      if (pins.ready[channel] === 1'b1)
        pending[i].accepted[channel]=1;
      else
        held[channel]=1;
      return;
    end
    `uvm_error("STIM_EXTRA",$sformatf("%s offer without an outstanding plan after request %0d",
                                     channel_name(channel),planned))
  endfunction

  function void write_stim_pins(thermo5_stimulus_pins_t pins);
    reconcile();
    if (!pins.reset_n) begin
      if (!in_reset) begin
        for (int i=pending.size()-1;i>=0;i--) begin
          if (pending[i].accepted == pending[i].plan.channels) continue;
          if (abort_on_reset) begin
            aborted++;
            pending.delete(i);
          end else begin
            carried++;
            pending[i].crossed_reset=1;
            pending[i].offered=pending[i].accepted;
            pending[i].age=0;
          end
        end
      end
      in_reset=1;
      held='0;
      return;
    end
    in_reset=0;
    for (int channel=0;channel<5;channel++) sample_channel(channel,pins);
    foreach (pending[i]) begin
      bit [4:0] missing_offers=pending[i].plan.channels & ~pending[i].offered & 5'b00111;
      // READY is owned by the DUT. Held VALID is a real launch even when no
      // handshake has happened; the phase-end check covers stalled leftovers.
      if (pending[i].retired || missing_offers==0) continue;
      pending[i].age++;
      if (pending[i].age == 1024 + longint'(pending[i].plan.delay_cycles))
        `uvm_error("STIM_TIMEOUT",$sformatf("request %0d waiting for pin offers: mask=%05b",
          pending[i].ordinal,missing_offers))
    end
  endfunction

  function void check_phase(uvm_phase phase);
    super.check_phase(phase);
    reconcile(1);
    foreach (pending[i])
      `uvm_error("STIM_PENDING",$sformatf("request %0d still live at test end; pin handshakes=%05b/%05b",
        pending[i].ordinal,pending[i].accepted,pending[i].plan.channels))
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("STIM_INTEGRITY",$sformatf("planned=%0d matched=%0d aborted=%0d carried=%0d",
                                        planned,matched,aborted,carried),UVM_NONE)
  endfunction
endclass
