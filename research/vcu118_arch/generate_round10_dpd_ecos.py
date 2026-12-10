#!/usr/bin/env python3
"""Generate isolated Round 10 E2/E3 DPD block candidates from product RTL."""
import argparse
import re
from pathlib import Path


DATA_ARRAYS = [
    "i_s0", "q_s0", "c1_re_s0", "c1_im_s0", "c3_re_s0", "c3_im_s0", "c5_re_s0", "c5_im_s0",
    "i_s1", "q_s1", "c1_re_s1", "c1_im_s1", "c3_re_s1", "c3_im_s1", "c5_re_s1", "c5_im_s1", "i_sq_s1", "q_sq_s1",
    "i_s2", "q_s2", "c1_re_s2", "c1_im_s2", "c3_re_s2", "c3_im_s2", "c5_re_s2", "c5_im_s2", "r2_s2",
    "i_s3", "q_s3", "c1_re_s3", "c1_im_s3", "c5_re_s3", "c5_im_s3", "c3r_r2_s3", "c3i_r2_s3", "r4_s3",
    "i_s4", "q_s4", "c1_re_s4", "c1_im_s4", "c3r_r2_s4", "c3i_r2_s4", "c5r_r4_s4", "c5i_r4_s4",
    "i_s5", "q_s5", "gain_re_s5", "gain_im_s5", "gain_c5_re_s5", "gain_c5_im_s5",
    "i_s6", "q_s6", "gain_re_s6", "gain_im_s6",
    "i_gr_s7", "q_gi_s7", "i_gi_s7", "q_gr_s7",
    "term_i_s8", "term_q_s8",
]
DATA_SCALARS = [
    "sum_i_pair0_s8", "sum_q_pair0_s8", "sum_i_pair1_s8", "sum_q_pair1_s8", "sum_i_s9", "sum_q_s9",
]


def sync_header(src):
    marker = "  wire pipe_ce = out_ready | !valid_pipe[PIPE_STAGES-1];\n"
    reset_sync = (
        "  // Capture asynchronous abort pulses and release the local functional reset\n"
        "  // only after two clk edges. Payload validity remains externally isolated\n"
        "  // until the synchronous control process has cleared its epoch state.\n"
        "  (* ASYNC_REG = \"TRUE\" *) reg [1:0] reset_release_sync;\n"
        "  always @(posedge clk or negedge rst_n) begin\n"
        "    if (!rst_n) reset_release_sync <= 2'b00;\n"
        "    else reset_release_sync <= {reset_release_sync[0], 1'b1};\n"
        "  end\n"
        "  wire functional_reset_n = reset_release_sync[1];\n"
    )
    assert src.count(marker) == 1
    src = src.replace(marker, reset_sync + marker)
    src = src.replace("  assign in_ready = pipe_ce;", "  assign in_ready = pipe_ce && functional_reset_n;")
    src = src.replace("  assign out_valid = valid_pipe[PIPE_STAGES-1];", "  assign out_valid = valid_pipe[PIPE_STAGES-1] && functional_reset_n;")
    src = src.replace("  assign i_out = sat_i_val;", "  assign i_out = functional_reset_n ? sat_i_val : {W{1'b0}};")
    src = src.replace("  assign q_out = sat_q_val;", "  assign q_out = functional_reset_n ? sat_q_val : {W{1'b0}};")
    return src


def split_source(src):
    start = src.index("  integer tap;\n  always @(posedge clk or negedge rst_n) begin")
    end = src.index("\n  end\n\nendmodule", start) + len("\n  end")
    return src[:start], src[end:]


def counters_block():
    return """  // Diagnostic counters retain asynchronous assertion as external state; they do not
  // qualify or enable any payload register. Counting resumes only after the local
  // reset synchronizer has released the DPD functional epoch.
  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      sample_count <= 32'd0;
      saturation_count <= 32'd0;
    end else if (functional_reset_n && pipe_ce) begin
      if (in_valid) sample_count <= sample_count + 32'd1;
      if (valid_pipe[PIPE_STAGES-1] && (sat_i || sat_q))
        saturation_count <= saturation_count + 32'd1;
    end
  end
"""


def generate_e2(src):
    prefix, suffix = split_source(src)
    process = src[len(prefix):len(src) - len(suffix)]
    process = process.replace("  integer tap;\n  always @(posedge clk or negedge rst_n) begin", "  integer tap;\n  always @(posedge clk) begin")
    process = process.replace("if (!rst_n) begin", "if (!functional_reset_n) begin", 1)
    process = process.replace("      sample_count <= 32'd0;\n", "", 1)
    process = process.replace("      saturation_count <= 32'd0;\n", "", 1)
    for name in DATA_SCALARS:
        process = process.replace(f"      {name} <= {{ACC_W{{1'b0}}}};\n", "", 1)
    process = process.replace("        sample_count <= sample_count + 32'd1;\n", "", 1)
    process = process.replace("      if (valid_pipe[PIPE_STAGES-1] && (sat_i || sat_q)) begin\n        saturation_count <= saturation_count + 32'd1;\n      end\n", "", 1)
    assert "sample_count <= sample_count +" not in process
    assert "saturation_count <= saturation_count +" not in process
    # E2 uses a synchronous functional reset for all payload storage in the same process.
    payload_clear = "      for (tap = 0; tap < MAX_TAPS; tap = tap + 1) begin\n"
    payload_clear += "".join(f"        {name}[tap] <= '0;\n" for name in DATA_ARRAYS)
    payload_clear += "      end\n"
    payload_clear += "".join(f"      {name} <= '0;\n" for name in DATA_SCALARS)
    reset_end = "      end\n    end else if (pipe_ce) begin"
    assert process.count(reset_end) == 1
    process = process.replace(reset_end, payload_clear + reset_end)
    return prefix + process + "\n\n" + counters_block() + suffix


def generate_e3(src):
    prefix, suffix = split_source(src)
    ctrl = """  integer tap_ctrl;
  integer tap_data;

  // Synchronous control state owns validity, tap qualification, and sample history.
  // The asynchronous reset only reaches the two-stage reset request synchronizer above.
  always @(posedge clk) begin
    if (!functional_reset_n) begin
      valid_pipe <= {PIPE_STAGES{1'b0}};
      for (tap_ctrl = 0; tap_ctrl < MAX_TAPS-1; tap_ctrl = tap_ctrl + 1) begin
        i_history[tap_ctrl] <= '0;
        q_history[tap_ctrl] <= '0;
      end
      for (tap_ctrl = 0; tap_ctrl < MAX_TAPS; tap_ctrl = tap_ctrl + 1) begin
        tap_enable_s0[tap_ctrl] <= 1'b0;
        tap_enable_s1[tap_ctrl] <= 1'b0;
        tap_enable_s2[tap_ctrl] <= 1'b0;
        tap_enable_s3[tap_ctrl] <= 1'b0;
        tap_enable_s4[tap_ctrl] <= 1'b0;
        tap_enable_s5[tap_ctrl] <= 1'b0;
        tap_enable_s6[tap_ctrl] <= 1'b0;
        tap_enable_s7[tap_ctrl] <= 1'b0;
      end
    end else if (pipe_ce) begin
      valid_pipe <= {valid_pipe[PIPE_STAGES-2:0], in_valid};
      for (tap_ctrl = 0; tap_ctrl < MAX_TAPS; tap_ctrl = tap_ctrl + 1) begin
        tap_enable_s0[tap_ctrl] <= in_valid && (tap_ctrl < active_taps);
        tap_enable_s1[tap_ctrl] <= tap_enable_s0[tap_ctrl];
        tap_enable_s2[tap_ctrl] <= tap_enable_s1[tap_ctrl];
        tap_enable_s3[tap_ctrl] <= tap_enable_s2[tap_ctrl];
        tap_enable_s4[tap_ctrl] <= tap_enable_s3[tap_ctrl];
        tap_enable_s5[tap_ctrl] <= tap_enable_s4[tap_ctrl];
        tap_enable_s6[tap_ctrl] <= tap_enable_s5[tap_ctrl];
        tap_enable_s7[tap_ctrl] <= tap_enable_s6[tap_ctrl];
      end
      if (in_valid) begin
        i_history[0] <= i_in;
        q_history[0] <= q_in;
        for (tap_ctrl = 1; tap_ctrl < MAX_TAPS-1; tap_ctrl = tap_ctrl + 1) begin
          i_history[tap_ctrl] <= i_history[tap_ctrl-1];
          q_history[tap_ctrl] <= q_history[tap_ctrl-1];
        end
      end
    end
  end

  // Unreset payload registers are separated from resettable control and are
  // driven only by the synchronous ready/valid pipeline enable. Their data is
  // externally hidden until the new validity epoch reaches the output.
  always @(posedge clk) begin
    if (pipe_ce) begin
      sum_i_pair0_s8 <= sum_i_pair0_comb;
      sum_q_pair0_s8 <= sum_q_pair0_comb;
      sum_i_pair1_s8 <= sum_i_pair1_comb;
      sum_q_pair1_s8 <= sum_q_pair1_comb;
      sum_i_s9 <= sum_i_pair0_s8 + sum_i_pair1_s8;
      sum_q_s9 <= sum_q_pair0_s8 + sum_q_pair1_s8;
      for (tap_data = 0; tap_data < MAX_TAPS; tap_data = tap_data + 1) begin
"""
    # Reuse the exact data-path assignments from the product process while removing
    # control, history, and counter updates. This avoids arithmetic/latency edits.
    data_start = src.index("        if (USE_EXTERNAL_TAPS != 0) begin", src.index("always @(posedge clk or negedge rst_n)"))
    data_end = src.index("\n      if (in_valid) begin\n        i_history[0]", data_start)
    data = src[data_start:data_end]
    data = re.sub(r"\btap\b", "tap_data", data)
    data = re.sub(r"^\s*tap_enable_s[0-7]\[tap_data\] <= .*?;\n", "", data, flags=re.M)
    # The original tap loop closes once after the final term_q assignment.
    assert not re.search(r"tap_enable_s[0-7]\[tap_data\]\s*<=", data)
    assert "tap_data" in data
    datapath = ctrl + data + "    end\n  end\n\n" + counters_block()
    return prefix + datapath + suffix


def generate_e4(src):
    e3 = generate_e3(src)
    old_sync = (
        "  // Capture asynchronous abort pulses and release the local functional reset\n"
        "  // only after two clk edges. Payload validity remains externally isolated\n"
        "  // until the synchronous control process has cleared its epoch state.\n"
        "  (* ASYNC_REG = \"TRUE\" *) reg [1:0] reset_release_sync;\n"
        "  always @(posedge clk or negedge rst_n) begin\n"
        "    if (!rst_n) reset_release_sync <= 2'b00;\n"
        "    else reset_release_sync <= {reset_release_sync[0], 1'b1};\n"
        "  end\n"
        "  wire functional_reset_n = reset_release_sync[1];\n"
    )
    request_sync = (
        "  // Convert any asynchronous reset pulse into a held request. Only the\n"
        "  // request synchronizer is an explicit, separately auditable cell.\n"
        "  wire functional_reset_active;\n"
        "  wire reset_isolated;\n"
        "  dpd_reset_request_sync u_reset_request_sync (\n"
        "    .clk(clk), .rst_n(rst_n),\n"
        "    .functional_reset_active(functional_reset_active),\n"
        "    .reset_isolated(reset_isolated)\n"
        "  );\n"
        "  wire functional_reset_n = !reset_isolated;\n"
    )
    assert e3.count(old_sync) == 1
    e3 = e3.replace(old_sync, request_sync, 1)
    assert e3.count("if (!functional_reset_n) begin") == 1
    e3 = e3.replace("if (!functional_reset_n) begin", "if (functional_reset_active) begin", 1)
    e3 = e3.replace(
        "\nendmodule\n\n`default_nettype wire\n",
        "\nendmodule\n\n" + """// Asynchronous-assert request capture followed by two unreset synchronizer
// stages. Functional control consumes only the final synchronous stage. The
// separate reset_isolated output is combinational and only gates the external
// ready/valid/data boundary while the request is in flight.
module dpd_reset_request_sync (
  input wire clk,
  input wire rst_n,
  output wire functional_reset_active,
  output wire reset_isolated
);
  (* ASYNC_REG = "TRUE" *) reg reset_request_capture;
  (* ASYNC_REG = "TRUE" *) reg [1:0] reset_request_sync;

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) reset_request_capture <= 1'b1;
    else reset_request_capture <= 1'b0;
  end

  always @(posedge clk) begin
    reset_request_sync <= {reset_request_sync[0], reset_request_capture};
  end

  assign functional_reset_active = reset_request_sync[1];
  assign reset_isolated = !rst_n || reset_request_capture ||
                          reset_request_sync[0] || reset_request_sync[1];
endmodule

`default_nettype wire
""",
        1,
    )
    return e3


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--source", type=Path, required=True)
    ap.add_argument("--out-dir", type=Path, required=True)
    args = ap.parse_args()
    raw = args.source.read_text()
    prepared = sync_header(raw)
    args.out_dir.mkdir(parents=True, exist_ok=True)
    (args.out_dir / "dpd_memory_poly_e2.v").write_text(generate_e2(prepared))
    (args.out_dir / "dpd_memory_poly_e3.v").write_text(generate_e3(prepared))
    (args.out_dir / "dpd_memory_poly_e4.v").write_text(generate_e4(prepared))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
