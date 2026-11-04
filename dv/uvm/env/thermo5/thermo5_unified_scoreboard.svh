// Monitor-only transaction checker. It reconstructs the 14:8 CDC gearbox
// stream from accepted AXIS beats and compares it with accepted CDC words.
// The PA oracle remains the independent static bit-true scoreboard; this
// component never uses DUT observations to synthesize expected PA values.
class thermo5_unified_scoreboard extends uvm_component;
  `uvm_component_utils(thermo5_unified_scoreboard)

  uvm_analysis_imp_event#(thermo5_transaction_event,
                          thermo5_unified_scoreboard) event_imp;
  thermo5_sku_config cfg;

  logic signed [15:0] expected_i_samples[$];
  logic signed [15:0] expected_q_samples[$];
  bit expected_start_samples[$];
  bit expected_end_samples[$];
  logic signed [15:0] expected_gain_samples[$];

  longint unsigned expected_event_id;
  int unsigned active_epoch;
  int unsigned expected_source_index, expected_cdc_index;
  int unsigned source_samples, cdc_samples, reset_discarded_samples;
  int unsigned source_beats, cdc_words, pa_words, axil_writes, axil_reads;
  int unsigned dsp_snapshots, ef2_words, ef2_stalls, reset_events;
  int unsigned cdc_data_mismatches, cdc_metadata_mismatches;
  int unsigned event_id_gaps, epoch_mismatches, index_mismatches;
  bit have_epoch, have_event_id;
  bit have_dpd_snapshot;
  int unsigned previous_dpd_samples[16];
  int unsigned previous_dpd_saturations[16];

  function new(string name, uvm_component parent);
    super.new(name,parent);
    event_imp=new("event_imp",this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(thermo5_sku_config)::get(this,"","cfg",cfg))
      `uvm_fatal("UNIFIED_SCOREBOARD_CFG","Unified scoreboard requires SKU configuration")
  endfunction

  function void clear_epoch_state(input int unsigned next_epoch);
    reset_discarded_samples += expected_i_samples.size();
    expected_i_samples.delete();
    expected_q_samples.delete();
    expected_start_samples.delete();
    expected_end_samples.delete();
    expected_gain_samples.delete();
    active_epoch=next_epoch;
    expected_source_index=0;
    expected_cdc_index=0;
    source_samples=0;
    cdc_samples=0;
    source_beats=0;
    cdc_words=0;
    pa_words=0;
    axil_writes=0;
    axil_reads=0;
    dsp_snapshots=0;
    ef2_words=0;
    ef2_stalls=0;
    have_dpd_snapshot=0;
  endfunction

  function void check_epoch(input int unsigned observed_epoch,
                            input string event_name);
    if (!have_epoch) begin
      active_epoch=observed_epoch;
      have_epoch=1;
    end else if (observed_epoch!=active_epoch) begin
      epoch_mismatches++;
      `uvm_error("UNIFIED_EPOCH",
        $sformatf("%s event epoch=%0d expected current epoch=%0d",
          event_name,observed_epoch,active_epoch))
    end
  endfunction

  function void write_event(thermo5_transaction_event tr);
    if (have_event_id && tr.event_id!=expected_event_id) begin
      event_id_gaps++;
      `uvm_error("UNIFIED_EVENT_ID",
        $sformatf("event ID=%0d expected=%0d kind=%0d",
          tr.event_id,expected_event_id,tr.kind))
    end
    have_event_id=1;
    expected_event_id=tr.event_id+1;

    if (tr.kind==THERMO5_EVENT_RESET) begin
      if (have_epoch && tr.epoch!=active_epoch+1) begin
        epoch_mismatches++;
        `uvm_error("UNIFIED_RESET_EPOCH",
          $sformatf("reset announced epoch=%0d after epoch=%0d",
            tr.epoch,active_epoch))
      end
      reset_events++;
      clear_epoch_state(tr.epoch);
      have_epoch=1;
      return;
    end

    check_epoch(tr.epoch,$sformatf("kind=%0d",tr.kind));
    case (tr.kind)
      THERMO5_EVENT_SOURCE_BEAT: check_source(tr);
      THERMO5_EVENT_CDC_WORD: check_cdc(tr);
      THERMO5_EVENT_PA_WORD: begin
        if (tr.local_index!=pa_words)
          index_error("PA",tr.local_index,pa_words);
        pa_words++;
      end
      THERMO5_EVENT_AXIL_WRITE: axil_writes++;
      THERMO5_EVENT_AXIL_READ: axil_reads++;
      THERMO5_EVENT_DSP_OBSERVATION: check_dsp(tr);
      THERMO5_EVENT_EF2_WORD: begin
        if (tr.local_index!=ef2_words)
          index_error("EF2",tr.local_index,ef2_words);
        ef2_words++;
      end
      THERMO5_EVENT_EF2_STALL: ef2_stalls++;
      default: begin end
    endcase
  endfunction

  function void check_source(thermo5_transaction_event tr);
    if (tr.local_index!=expected_source_index)
      index_error("AXIS",tr.local_index,expected_source_index);
    expected_source_index++;
    source_beats++;
    for (int lane=0;lane<14;lane++) begin
      expected_i_samples.push_back($signed(tr.source_i[lane*16+:16]));
      expected_q_samples.push_back($signed(tr.source_q[lane*16+:16]));
      expected_start_samples.push_back((lane==0) && tr.frame_start);
      expected_end_samples.push_back((lane==13) && tr.tlast);
      expected_gain_samples.push_back(tr.frame_gain);
    end
    source_samples+=14;
  endfunction

  function void check_cdc(thermo5_transaction_event tr);
    logic [127:0] expected_i, expected_q;
    logic [15:0] expected_gain;
    bit expected_start, expected_end;

    if (tr.local_index!=expected_cdc_index)
      index_error("CDC",tr.local_index,expected_cdc_index);
    expected_cdc_index++;
    cdc_words++;
    if (expected_i_samples.size()<8) begin
      cdc_data_mismatches++;
      `uvm_error("UNIFIED_CDC_UNDERFLOW",
        $sformatf("CDC word %0d has only %0d independently queued source samples",
          tr.local_index,expected_i_samples.size()))
      return;
    end

    expected_i='0;
    expected_q='0;
    expected_start=0;
    expected_end=0;
    expected_gain='0;
    for (int lane=0;lane<8;lane++) begin
      logic signed [15:0] expected_i_sample, expected_q_sample;
      bit sample_start, sample_end;
      logic signed [15:0] sample_gain;
      expected_i_sample=expected_i_samples.pop_front();
      expected_q_sample=expected_q_samples.pop_front();
      sample_start=expected_start_samples.pop_front();
      sample_end=expected_end_samples.pop_front();
      sample_gain=expected_gain_samples.pop_front();
      expected_i[lane*16+:16]=expected_i_sample;
      expected_q[lane*16+:16]=expected_q_sample;
      if (sample_start) begin
        if (lane==0) begin
          expected_start=1;
          expected_gain=sample_gain;
        end
      end
      if (sample_end) expected_end=1;
    end
    cdc_samples+=8;

    if (tr.cdc_i!==expected_i || tr.cdc_q!==expected_q) begin
      cdc_data_mismatches++;
      `uvm_error("UNIFIED_CDC_DATA",
        $sformatf("epoch=%0d cdc_word=%0d I got=%032h expected=%032h; Q got=%032h expected=%032h",
          active_epoch,tr.local_index,tr.cdc_i,expected_i,tr.cdc_q,expected_q))
    end
    if (tr.cdc_frame_start!==expected_start ||
        tr.cdc_frame_end!==expected_end ||
        (expected_start && tr.cdc_frame_gain!==expected_gain)) begin
      cdc_metadata_mismatches++;
      `uvm_error("UNIFIED_CDC_METADATA",
        $sformatf("epoch=%0d word=%0d start=%b/%b end=%b/%b gain=%0d/%0d",
          active_epoch,tr.local_index,tr.cdc_frame_start,expected_start,
          tr.cdc_frame_end,expected_end,$signed(tr.cdc_frame_gain),
          $signed(expected_gain)))
    end
  endfunction

  function void check_dsp(thermo5_transaction_event tr);
    dsp_snapshots++;
    for (int lane=0;lane<16;lane++) begin
      if (have_dpd_snapshot &&
          (tr.dpd_samples[lane]<previous_dpd_samples[lane] ||
           tr.dpd_saturations[lane]<previous_dpd_saturations[lane])) begin
        `uvm_error("UNIFIED_DPD_COUNTER",
          $sformatf("epoch=%0d lane=%0d sample/saturation counter decreased",
            active_epoch,lane))
      end
      previous_dpd_samples[lane]=tr.dpd_samples[lane];
      previous_dpd_saturations[lane]=tr.dpd_saturations[lane];
    end
    if (tr.dpd_active_taps<1 || tr.dpd_active_taps>4)
      `uvm_error("UNIFIED_DPD_TAPS",
        $sformatf("observed active DPD taps outside RTL legal range: %0d",
          tr.dpd_active_taps))
    have_dpd_snapshot=1;
  endfunction

  function void index_error(input string stage,
                            input int unsigned observed,
                            input int unsigned expected);
    index_mismatches++;
    `uvm_error("UNIFIED_STAGE_INDEX",
      $sformatf("%s local index=%0d expected=%0d in epoch=%0d",
        stage,observed,expected,active_epoch))
  endfunction

  function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    `uvm_info("THERMO5_UNIFIED_SCOREBOARD",
      $sformatf("epoch=%0d source_beats=%0d source_samples=%0d cdc_words=%0d cdc_samples=%0d queued_samples=%0d discarded_on_reset=%0d pa_words=%0d axil_wr=%0d axil_rd=%0d dsp_snapshots=%0d ef2_words=%0d ef2_stalls=%0d resets=%0d cdc_data_mismatch=%0d cdc_metadata_mismatch=%0d event_id_gaps=%0d epoch_mismatch=%0d index_mismatch=%0d",
        active_epoch,source_beats,source_samples,cdc_words,cdc_samples,
        expected_i_samples.size(),reset_discarded_samples,pa_words,
        axil_writes,axil_reads,dsp_snapshots,ef2_words,ef2_stalls,reset_events,
        cdc_data_mismatches,cdc_metadata_mismatches,event_id_gaps,
        epoch_mismatches,index_mismatches),UVM_NONE)
  endfunction
endclass
