# Contributing

## Scope

This repository is a reusable DSM digital IP handoff package. Keep changes
focused on RTL quality, MATLAB/RTL bit-true behavior, verification, IP
packaging, synthesis evidence, and documentation.

## Development Rules

- Keep documentation in English.
- Do not add personal information, passwords, server addresses, license files,
  or private account data.
- Do not commit generated Vivado/XSim logs or local tool caches.
- Preserve bit-true behavior unless the change is intentional and documented.
- Update docs when changing interfaces, register maps, latency, fixed-point
  formats, or verification status.

## Checks

Run the relevant checks before opening a pull request:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\verification\directed\subsystem\tx_frontend\run_xsim_thermo5_i2_d1_axis.ps1 -VectorDir .\runs\uvm_thermo5_i2_d1\vectors
```

Each directed runner sits beside its testbench; see
`verification/directed/RUN_REGRESSION.md` for the full list. Linux VCS/UVM
checks are listed in `docs/ai-native/commands.md`.

For IP wrapper changes:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\ip\package_vivado_ip.ps1
```

If a licensed tool is unavailable, state clearly which checks were not run.
