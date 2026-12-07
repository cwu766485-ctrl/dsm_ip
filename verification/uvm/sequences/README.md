# Thermo5 Sequences

The common directory contains the AXI-Lite register access sequence, the
source packet sequence and shared scenario inputs for reset and random
dataflow. Reset tests qualify FIFO occupancy and PA stall from sampled
interface state.

The virtual directory contains the cross-agent packet and multi-epoch
lifecycle sequences. The packet virtual sequence drives prefill, RUN, STOP
and drained STATUS polling. The stateful virtual sequence coordinates RAL,
randomized CSR timing, the source and PA sink, reset and configuration-epoch
checks. Test classes set up the environment, select sequences and control
objections. Monitors and scoreboards check observed behavior.
