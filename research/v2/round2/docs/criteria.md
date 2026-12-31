# Frozen Round 2 evaluation criteria

Source: incoming `DSM_V2.0_Round2_Codex_Prompt.md`, section 5, and the nested feasibility plan section 4.1. The input archive and prompt hashes are recorded in the run manifest. These are the supplied criteria, not thresholds fitted to experimental results.

- X: zero external cycle/bit mismatch, no dropped or repeated transaction, II=1, target core clock 218.75 MHz. Area reduction at least 15% or energy per valid position at least 10%, other metric not worse by more than 3%. B/C incremental improvement at least 5% over the strongest simple solution or a timing constraint that the simple solution cannot meet. Conditional small-core admission until full same-stage evidence exists.
- S: absolute main-band mismatch no greater than 0.05 dB. Matched holdout median corrected error reduction at least 10% and worst-side ACLR change P10 at least -0.2 dB, or median ACLR improvement at least 1 dB and error increase not above 2%. Absolute mask/spurs and operating interval remain essential.
- Y: total error reduction at least 5% or relevant spur reduction at least 3 dB against both native and strongest simple assignment. Flip increase no greater than 5%; no adjacent-band violation. Hypothetical channels cannot support product admission without physical evidence.
