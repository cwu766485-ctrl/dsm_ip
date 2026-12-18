# XSDB 2026.1 local JTAG-boot deployment. Sourcing defines the procedure only.
proc gate3_select {name} {
    set matches [targets -target-properties -filter [format {name == "%s"} $name]]
    if {[llength $matches] != 1} { error "Expected exactly one target $name" }
    targets -set -filter [format {name == "%s"} $name]
}
proc gate3_read {address} {
    set result [mrd -value $address 1]
    if {[llength $result] != 1} { error "Invalid MMIO read at $address" }
    return [expr {[lindex $result 0] & 0xffffffff}]
}
proc gate3_deploy {sku mode directory} {
    if {$sku ni {ef1 mash11} || $mode ni {probe gate2 board_test}} { error "Invalid deployment profile" }
    connect
    puts [jtag targets]
    puts [targets]
    set devices [jtag targets -target-properties -nocase -filter {name =~ "xczu15eg*"}]
    if {[llength $devices] != 1} { error "Expected one XCZU15EG JTAG device" }
    gate3_select PSU
    # Verify A53 target uniqueness before changing any hardware state.
    gate3_select {Cortex-A53 #0}
    gate3_select PSU
    puts "G3_JTAG_IDENTIFIED"
    if {$mode eq "probe"} { return }
    set image [file join $directory gate2.bit]
    set init [file join $directory psu_init.tcl]
    set elf [file join $directory [expr {$mode eq "gate2" ? "gate2_tx.elf" : "gate3_board_test.elf"}]]
    foreach path [list $image $init $elf] {
        if {![file isfile $path]} { error "Missing deployment artifact $path" }
    }
    # UG1725 JTAG boot sequence: PL configuration, PS init, isolation, PL reset.
    # XSDB refuses implicit FPGA selection if multiple supported devices exist.
    fpga -file $image
    puts "G3_PL_PROGRAMMED"
    gate3_select PSU
    uplevel #0 [list source $init]
    psu_init
    after 1000
    psu_ps_pl_isolation_removal
    after 1000
    psu_ps_pl_reset_config
    after 1000
    puts "G3_PS_INITIALIZED"
    # Dedicated JTAG-boot board, before ELF download. Preserve scratch contents.
    set scratch 0x01000000
    set previous [gate3_read $scratch]
    set status [catch {
        foreach word {0xa55aa55a 0x5aa55aa5} {
            mwr $scratch $word
            if {[gate3_read $scratch] != $word} { error "DDR scratch mismatch" }
        }
    } reason]
    mwr $scratch $previous
    if {$status} { error $reason }
    puts "G3_DDR_SCRATCH_OK"
    if {[gate3_read 0xa0010000] != 0x47415432 || [gate3_read 0xa000000c] != 0x54483501} {
        error "Board Status or DSM ID mismatch"
    }
    set board [gate3_read 0xa0010014]
    set expected [expr {$sku eq "mash11" ? 8 : 0}]
    if {($board & 9) != (1 | $expected)} { error "Reset not ready or wrong SKU" }
    if {[gate3_read 0xa0010004] != 0} { error "Unexpected initial board fault" }
    puts "G3_BOARD_ID_OK sku=$sku"
    gate3_select {Cortex-A53 #0}
    rst -processor
    dow $elf
    puts "G3_ELF_DOWNLOADED"
    con
    puts "G3_RUN_ISSUED"
}

if {[info exists ::env(G3_MODE)]} {
    if {[catch {gate3_deploy $::env(G3_SKU) $::env(G3_MODE) [file join [pwd] $::env(G3_SKU)]} reason]} {
        puts stderr "G3_DEPLOY_FAILED: $reason"
        exit 1
    }
    exit 0
}
